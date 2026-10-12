import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Google Play is the entitlement source on Android. Windows receives a local
/// copy through the paired bridge; without a server it cannot independently
/// verify Google Play ownership.
class SubscriptionService extends ChangeNotifier {
  static const productId = String.fromEnvironment(
    'PLAY_SUBSCRIPTION_PRODUCT_ID',
    defaultValue: 'api_saver_quarterly',
  );
  static const _entitlementKey = 'subscription.play_entitled';
  final _store = InAppPurchase.instance;
  final _storage = const FlutterSecureStorage();
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _product;
  String? _message;
  bool _storeAvailable = false;
  bool _busy = false;
  bool _hasActiveSubscription = false;
  bool _initialized = false;

  String? get message => _message;
  ProductDetails? get product => _product;
  DateTime? get expiresAt => null;
  bool get isBusy => _busy;
  bool get hasActiveSubscription => _hasActiveSubscription;
  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  bool get canPurchaseOnAndroid =>
      isAndroid && _storeAvailable && _product != null;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _hasActiveSubscription =
        await _storage.read(key: _entitlementKey) == 'true';
    if (isAndroid) {
      _purchaseSubscription = _store.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (Object e) => _setMessage('Google Play purchase error: $e'),
      );
      await _loadStoreProduct();
      await restoreAndroidPurchases();
    }
    notifyListeners();
  }

  Future<void> _loadStoreProduct() async {
    try {
      _storeAvailable = await _store.isAvailable();
      if (!_storeAvailable) {
        _setMessage('Google Play Billing is unavailable on this device.');
        return;
      }
      final response = await _store.queryProductDetails({productId});
      _product =
          response.productDetails.where((p) => p.id == productId).firstOrNull;
      _setMessage(_product == null
          ? 'Configure the $productId subscription in Play Console.'
          : response.error?.message);
      notifyListeners();
    } on PlatformException catch (e) {
      _setMessage(e.message ?? 'Could not connect to Google Play Billing.');
    }
  }

  Future<void> buyAndroidSubscription() async {
    final p = _product;
    if (!canPurchaseOnAndroid || p == null) {
      _setMessage('Google Play subscription is not available yet.');
      return;
    }
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final started = await _store.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: p));
      if (!started) {
        _busy = false;
        _setMessage('Google Play did not start the purchase.');
      }
    } catch (e) {
      _busy = false;
      _setMessage('Could not start the Google Play purchase: $e');
    }
  }

  Future<void> restoreAndroidPurchases() async {
    if (!isAndroid) return;
    _busy = true;
    _message = 'Checking Google Play purchases…';
    notifyListeners();
    try {
      await _store.restorePurchases();
      // The purchase stream reports restored purchases asynchronously. Leave
      // cached entitlement unchanged until that response arrives.
    } catch (e) {
      _busy = false;
      _setMessage('Could not restore purchases: $e');
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    bool found = false;
    for (final p in purchases.where((p) => p.productID == productId)) {
      if (p.status == PurchaseStatus.pending) {
        _busy = true;
        _setMessage('Waiting for Google Play…');
      } else if (p.status == PurchaseStatus.error ||
          p.status == PurchaseStatus.canceled) {
        _busy = false;
        _setMessage(p.error?.message ?? 'Purchase cancelled.');
      } else if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        found = true;
        if (p.pendingCompletePurchase) await _store.completePurchase(p);
      }
    }
    if (purchases.any((p) =>
        p.status == PurchaseStatus.restored ||
        p.status == PurchaseStatus.purchased)) {
      _hasActiveSubscription = found;
      await _persist();
      _busy = false;
      _setMessage(found
          ? 'Google Play subscription active on this device.'
          : 'No active subscription found.');
    }
    notifyListeners();
  }

  /// Called on Windows after an authenticated Android bridge sync.
  Future<void> setPairedAndroidEntitlement(bool active) async {
    _hasActiveSubscription = active;
    await _persist();
    _setMessage(active
        ? 'Subscription synced from paired Android.'
        : 'Paired Android reports no active subscription.');
  }

  Future<void> _persist() =>
      _storage.write(key: _entitlementKey, value: '$_hasActiveSubscription');

  Future<void> refreshEntitlement() async {
    if (isAndroid) {
      await restoreAndroidPurchases();
    } else {
      notifyListeners();
    }
  }

  void _setMessage(String? value) {
    _message = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
