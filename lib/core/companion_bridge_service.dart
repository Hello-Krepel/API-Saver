import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import '../models/api_key.dart';
import '../models/usage_log.dart';

typedef VaultKeysFetcher = List<ApiKey>? Function();
typedef KeyUpdater = Future<void> Function(ApiKey key);
typedef KeyAdder = Future<void> Function(ApiKey key);
typedef SubscriptionUpdater = Future<void> Function(bool active);

const int _kBridgePort = 41233;

Response _jsonResponse(Object body, {int status = 200}) => Response(
      status,
      body: jsonEncode(body),
      headers: {
        'Content-Type': 'application/json',
        'X-Content-Type-Options': 'nosniff'
      },
    );

class CompanionBridgeService {
  HttpServer? _server;
  String _pairingToken = '';
  String _pairingPin = '';
  bool _isVaultUnlocked = false;
  int _failedAuthAttempts = 0;
  DateTime? _authBlockedUntil;
  VaultKeysFetcher? _keysFetcher;
  KeyUpdater? _keyUpdater;
  KeyAdder? _keyAdder;
  SubscriptionUpdater? _subscriptionUpdater;

  // In-flight & recent request deduplication caches (TTL: 60 seconds)
  final Map<String, ApiKey> _processedRequestIds = {};
  final Map<String, ApiKey> _recentAddedKeys = {};
  final Map<String, DateTime> _cacheTimestamps = {};

  bool get isRunning => _server != null;
  bool get isCloudConnected => false;
  int get port => _kBridgePort;
  String get pairingToken => _pairingToken;
  String get pairingPin => _pairingPin;

  void configure({
    required String pairingToken,
    String? pairingPin,
    required VaultKeysFetcher keysFetcher,
    required KeyUpdater keyUpdater,
    KeyAdder? keyAdder,
    SubscriptionUpdater? subscriptionUpdater,
  }) {
    _pairingToken = pairingToken;
    if (pairingPin != null) _pairingPin = pairingPin;
    _keysFetcher = keysFetcher;
    _keyUpdater = keyUpdater;
    if (keyAdder != null) _keyAdder = keyAdder;
    if (subscriptionUpdater != null) _subscriptionUpdater = subscriptionUpdater;
  }

  void setVaultUnlocked(bool unlocked) {
    _isVaultUnlocked = unlocked;
  }

  Future<void> start() async {
    // The public MQTT relay was removed: its public topics exposed pairing
    // credentials and API key payloads to other broker clients.
    if (_server != null) return;
    try {
      final router = Router();

      router.get('/status', _handleStatus);
      router.get('/keys', _handleListKeys);
      router.get('/keys/<id>', _handleGetKey);
      router.post('/keys', _handleAddKey);
      router.post('/subscription', _handleSubscription);

      final pipeline = const Pipeline()
          .addMiddleware(_authMiddleware)
          .addHandler(router.call);

      _server =
          await shelf_io.serve(pipeline, InternetAddress.anyIPv4, _kBridgePort);
      debugPrint(
          '[CompanionBridge] Local HTTP server listening on 0.0.0.0:$_kBridgePort');
    } catch (e) {
      debugPrint('[CompanionBridge] Local HTTP server failed to start: $e');
    }
  }

  Future<void> stop() async {
    // Stop local server
    await _server?.close(force: true);
    _server = null;

    debugPrint('[CompanionBridge] Service stopped.');
  }

  // --- Local HTTP Middleware & Handlers ---

  Middleware get _authMiddleware => (Handler inner) {
        return (Request request) {
          final blockedUntil = _authBlockedUntil;
          if (blockedUntil != null && DateTime.now().isBefore(blockedUntil)) {
            return _jsonResponse(
                {'error': 'Too many failed attempts. Try again shortly.'},
                status: 429);
          }

          final auth = (request.headers['authorization'] ?? '').trim();
          String token = '';
          if (auth.toLowerCase().startsWith('bearer ')) {
            token = auth.substring(7).replaceAll(RegExp(r'\s+'), '');
          } else {
            token = auth.replaceAll(RegExp(r'\s+'), '');
          }

          final expectedToken = _pairingToken.replaceAll(RegExp(r'\s+'), '');
          final expectedPin = _pairingPin.replaceAll(RegExp(r'\s+'), '');

          final matchesToken = expectedToken.isNotEmpty &&
              token.toLowerCase() == expectedToken.toLowerCase();
          final matchesPin = expectedPin.isNotEmpty && token == expectedPin;

          if (!matchesToken && !matchesPin) {
            _failedAuthAttempts++;
            if (_failedAuthAttempts >= 5) {
              _failedAuthAttempts = 0;
              _authBlockedUntil =
                  DateTime.now().add(const Duration(minutes: 1));
            }
            return _jsonResponse({'error': 'Unauthorized'}, status: 401);
          }
          _failedAuthAttempts = 0;
          _authBlockedUntil = null;
          return inner(request);
        };
      };

  Response _handleStatus(Request request) {
    return _jsonResponse({
      'status': _isVaultUnlocked ? 'unlocked' : 'locked',
      'port': _kBridgePort,
      'cloudConnected': false,
    });
  }

  Future<Response> _handleSubscription(Request request) async {
    try {
      final body =
          jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      final active = body['active'];
      if (active is! bool) {
        return _jsonResponse({'error': 'Invalid entitlement'}, status: 400);
      }
      await _subscriptionUpdater?.call(active);
      return _jsonResponse({'success': true, 'active': active});
    } catch (e) {
      return _jsonResponse({'error': e.toString()}, status: 400);
    }
  }

  Response _handleListKeys(Request request) {
    if (!_isVaultUnlocked) {
      return _jsonResponse({'error': 'Vault is locked'}, status: 403);
    }
    final keys = _keysFetcher?.call() ?? [];
    final masked = keys
        .map((k) => {
              'id': k.id,
              'name': k.name,
              'service': k.service,
              'environment': k.environment,
              'preview': k.keyValue.length > 8
                  ? '${k.keyValue.substring(0, 4)}••••${k.keyValue.substring(k.keyValue.length - 4)}'
                  : '••••••••',
            })
        .toList();
    return _jsonResponse(masked);
  }

  Future<Response> _handleGetKey(Request request, String id) async {
    if (!_isVaultUnlocked) {
      return _jsonResponse({'error': 'Vault is locked'}, status: 403);
    }
    final keys = _keysFetcher?.call() ?? [];
    try {
      final key = keys.firstWhere((k) => k.id == id);
      key.addUsageLog(UsageLog(
        timestamp: DateTime.now(),
        action: 'accessed via Android companion app (local bridge)',
      ));
      await _keyUpdater?.call(key);
      return _jsonResponse({
        'id': key.id,
        'name': key.name,
        'service': key.service,
        'environment': key.environment,
        'keyValue': key.keyValue,
      });
    } catch (_) {
      return _jsonResponse({'error': 'Key not found'}, status: 404);
    }
  }

  void _cleanupExpiredDeduplication() {
    final now = DateTime.now();
    final expiredKeys = <String>[];
    _cacheTimestamps.forEach((key, time) {
      if (now.difference(time).inSeconds > 60) {
        expiredKeys.add(key);
      }
    });
    for (final key in expiredKeys) {
      _cacheTimestamps.remove(key);
      _processedRequestIds.remove(key);
      _recentAddedKeys.remove(key);
    }
  }

  Future<ApiKey> _processAddKey({
    required Map<String, dynamic> keyMap,
    required String source,
    String? reqId,
  }) async {
    _cleanupExpiredDeduplication();

    final name = keyMap['name']?.toString().trim() ?? '';
    final keyValue = keyMap['keyValue']?.toString().trim() ?? '';
    final service = keyMap['service']?.toString().trim() ?? 'Other';
    final environment = keyMap['environment']?.toString().trim() ?? 'prod';
    final clientKeyId = keyMap['id']?.toString().trim() ?? '';

    if (name.isEmpty || keyValue.isEmpty) {
      throw ArgumentError('Name and keyValue are required');
    }

    // 1. Check if request ID was already processed
    if (reqId != null &&
        reqId.isNotEmpty &&
        _processedRequestIds.containsKey(reqId)) {
      debugPrint('[CompanionBridge] Deduplicating add key by reqId: $reqId');
      return _processedRequestIds[reqId]!;
    }

    // 2. Check if identical key was recently added (by client key ID or signature)
    final signature =
        '${service.toLowerCase()}::${name.toLowerCase()}::$keyValue';
    if (clientKeyId.isNotEmpty && _recentAddedKeys.containsKey(clientKeyId)) {
      debugPrint(
          '[CompanionBridge] Deduplicating add key by clientKeyId: $clientKeyId');
      return _recentAddedKeys[clientKeyId]!;
    }
    if (_recentAddedKeys.containsKey(signature)) {
      debugPrint(
          '[CompanionBridge] Deduplicating add key by signature: $signature');
      return _recentAddedKeys[signature]!;
    }

    final newKey = ApiKey(
      id: clientKeyId.isNotEmpty
          ? clientKeyId
          : 'key_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      keyValue: keyValue,
      service: service,
      environment: environment,
      created: DateTime.now(),
    );

    newKey.addUsageLog(UsageLog(
      timestamp: DateTime.now(),
      action: 'created via companion app ($source)',
    ));

    await _keyAdder?.call(newKey);

    final now = DateTime.now();
    if (reqId != null && reqId.isNotEmpty) {
      _processedRequestIds[reqId] = newKey;
      _cacheTimestamps[reqId] = now;
    }
    if (clientKeyId.isNotEmpty) {
      _recentAddedKeys[clientKeyId] = newKey;
      _cacheTimestamps[clientKeyId] = now;
    }
    _recentAddedKeys[signature] = newKey;
    _cacheTimestamps[signature] = now;

    return newKey;
  }

  Future<Response> _handleAddKey(Request request) async {
    if (!_isVaultUnlocked) {
      return _jsonResponse({'error': 'Vault is locked'}, status: 403);
    }
    try {
      final body = await request.readAsString();
      final keyMap = jsonDecode(body) as Map<String, dynamic>;
      final newKey = await _processAddKey(
        keyMap: keyMap,
        source: 'local bridge',
      );
      return _jsonResponse({
        'status': 201,
        'success': true,
        'key': {
          'id': newKey.id,
          'name': newKey.name,
          'service': newKey.service,
        },
      }, status: 201);
    } catch (e) {
      return _jsonResponse({'error': e.toString()}, status: 400);
    }
  }
}
