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

const int _kBridgePort = 41233;

/// Headers added to every response for CORS + security.
Map<String, String> get _corsHeaders => {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Authorization, Content-Type',
      'X-Content-Type-Options': 'nosniff',
    };

Response _jsonResponse(Object body, {int status = 200}) => Response(
      status,
      body: jsonEncode(body),
      headers: {
        'Content-Type': 'application/json',
        ..._corsHeaders,
      },
    );

class BrowserBridgeService {
  HttpServer? _server;
  String _pairingToken = '';
  bool _isVaultUnlocked = false;
  VaultKeysFetcher? _keysFetcher;
  KeyUpdater? _keyUpdater;

  bool get isRunning => _server != null;

  void configure({
    required String pairingToken,
    required VaultKeysFetcher keysFetcher,
    required KeyUpdater keyUpdater,
  }) {
    _pairingToken = pairingToken;
    _keysFetcher = keysFetcher;
    _keyUpdater = keyUpdater;
  }

  void setVaultUnlocked(bool unlocked) {
    _isVaultUnlocked = unlocked;
  }

  Future<void> start() async {
    if (_server != null) return;
    try {
      final router = Router();

      // Handle CORS preflight
      router.options('/<ignored|.*>', (Request req) => Response.ok(
            null,
            headers: _corsHeaders,
          ));

      router.get('/status', _handleStatus);
      router.get('/keys', _handleListKeys);
      router.get('/keys/<id>', _handleGetKey);

      final pipeline = const Pipeline()
          .addMiddleware(_authMiddleware)
          .addHandler(router.call);

      _server = await shelf_io.serve(pipeline, InternetAddress.loopbackIPv4, _kBridgePort);
      debugPrint('[BrowserBridge] Listening on port $_kBridgePort');
    } catch (e) {
      debugPrint('[BrowserBridge] Failed to start: $e');
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    debugPrint('[BrowserBridge] Server stopped.');
  }

  /// Middleware to validate the Bearer token on every request (except OPTIONS).
  Middleware get _authMiddleware => (Handler inner) {
        return (Request request) {
          // Allow CORS preflight
          if (request.method == 'OPTIONS') return inner(request);

          final auth = request.headers['authorization'] ?? '';
          if (!auth.startsWith('Bearer ') ||
              auth.substring(7) != _pairingToken) {
            return _jsonResponse({'error': 'Unauthorized'}, status: 401);
          }
          return inner(request);
        };
      };

  Response _handleStatus(Request request) {
    return _jsonResponse({
      'status': _isVaultUnlocked ? 'unlocked' : 'locked',
      'port': _kBridgePort,
    });
  }

  Response _handleListKeys(Request request) {
    if (!_isVaultUnlocked) {
      return _jsonResponse({'error': 'Vault is locked'}, status: 403);
    }
    final keys = _keysFetcher?.call() ?? [];
    final masked = keys.map((k) => {
          'id': k.id,
          'name': k.name,
          'service': k.service,
          'environment': k.environment,
          'preview': k.keyValue.length > 8
              ? '${k.keyValue.substring(0, 4)}••••${k.keyValue.substring(k.keyValue.length - 4)}'
              : '••••••••',
        }).toList();
    return _jsonResponse(masked);
  }

  Future<Response> _handleGetKey(Request request, String id) async {
    if (!_isVaultUnlocked) {
      return _jsonResponse({'error': 'Vault is locked'}, status: 403);
    }
    final keys = _keysFetcher?.call() ?? [];
    try {
      final key = keys.firstWhere((k) => k.id == id);
      // Log the browser access
      key.addUsageLog(UsageLog(
        timestamp: DateTime.now(),
        action: 'accessed via browser extension',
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
}
