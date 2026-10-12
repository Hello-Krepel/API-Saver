import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

// This server intentionally has no production mode. It is a local development
// sandbox only: it does not contact Google Play or a payment processor.
final Map<String, DateTime> _entitlements = {};
const _quarter = Duration(days: 90);

Future<void> main() async {
  if (!const bool.fromEnvironment('PAYMENTS_SANDBOX')) {
    stderr.writeln(
      'Refusing to start. Enable only for local testing with '
      '--define=PAYMENTS_SANDBOX=true.',
    );
    exitCode = 64;
    return;
  }

  final bindAddress =
      Platform.environment['BILLING_SANDBOX_BIND'] ?? '127.0.0.1';
  final port =
      int.tryParse(Platform.environment['BILLING_SANDBOX_PORT'] ?? '') ?? 8787;
  final router = Router()
    ..get('/health', (_) => _json({'ok': true, 'mode': 'sandbox'}))
    ..get('/v1/subscription/status', _status)
    ..post('/v1/subscription/google/verify', _verifyGoogleTestPurchase)
    ..post('/v1/subscription/windows/test-checkout', _windowsTestCheckout);

  final handler =
      Pipeline().addMiddleware(logRequests()).addHandler(router.call);
  final server = await shelf_io.serve(handler, bindAddress, port);
  stdout.writeln(
      'Payment sandbox listening on http://${server.address.address}:${server.port}');
  stdout.writeln(
      'Sandbox only. Do not expose this server to the public internet.');
}

Response _status(Request request) {
  final accountId = request.url.queryParameters['accountId'];
  if (!_validAccountId(accountId)) return _badAccount();
  return _entitlementResponse(accountId!);
}

Future<Response> _verifyGoogleTestPurchase(Request request) async {
  final body = await _readBody(request);
  if (body == null) return _json({'error': 'Invalid JSON body.'}, status: 400);
  final accountId = body['accountId']?.toString();
  final token = body['purchaseToken']?.toString().trim() ?? '';
  final productId = body['productId']?.toString();
  if (!_validAccountId(accountId)) return _badAccount();
  if (productId != 'api_saver_quarterly') {
    return _json({'error': 'Unknown sandbox product.'}, status: 400);
  }
  if (token.isEmpty) {
    return _json({'error': 'Google Play did not provide a purchase token.'},
        status: 400);
  }

  // Sandbox behavior only. Production must call Google Play Developer API
  // and bind the verified purchase to an authenticated account.
  _entitlements[accountId!] = DateTime.now().toUtc().add(_quarter);
  return _entitlementResponse(accountId,
      extra: {'verified': true, 'sandbox': true});
}

Future<Response> _windowsTestCheckout(Request request) async {
  final body = await _readBody(request);
  if (body == null) return _json({'error': 'Invalid JSON body.'}, status: 400);
  final accountId = body['accountId']?.toString();
  if (!_validAccountId(accountId)) return _badAccount();
  final outcome = body['outcome']?.toString();
  if (outcome != 'approved' && outcome != 'declined') {
    return _json({'error': 'Outcome must be approved or declined.'},
        status: 400);
  }

  if (outcome == 'approved') {
    _entitlements[accountId!] = DateTime.now().toUtc().add(_quarter);
  }
  return _entitlementResponse(accountId!, extra: {
    'sandbox': true,
    'checkoutOutcome': outcome,
  });
}

Response _entitlementResponse(String accountId,
    {Map<String, Object?> extra = const {}}) {
  final expiry = _entitlements[accountId];
  final active = expiry != null && expiry.isAfter(DateTime.now().toUtc());
  if (!active) _entitlements.remove(accountId);
  return _json({
    'accountId': accountId,
    'active': active,
    'expiresAt': active ? expiry.toIso8601String() : null,
    ...extra,
  });
}

bool _validAccountId(String? value) =>
    value != null && RegExp(r'^[a-zA-Z0-9._@+-]{1,120}$').hasMatch(value);

Response _badAccount() => _json({
      'error':
          'Use a sandbox account ID (1–120 letters, numbers, . _ @ + or -).'
    }, status: 400);

Future<Map<String, dynamic>?> _readBody(Request request) async {
  try {
    final decoded = jsonDecode(await request.readAsString());
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}

Response _json(Map<String, Object?> body, {int status = 200}) => Response(
      status,
      body: jsonEncode(body),
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
