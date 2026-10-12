import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../../core/subscription_service.dart';

class CompanionBridgeClientDialog extends StatefulWidget {
  const CompanionBridgeClientDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
        context: context,
        builder: (_) => const CompanionBridgeClientDialog(),
      );

  @override
  State<CompanionBridgeClientDialog> createState() =>
      _CompanionBridgeClientDialogState();
}

class _CompanionBridgeClientDialogState
    extends State<CompanionBridgeClientDialog> {
  final _addressController = TextEditingController();
  final _pinController = TextEditingController();
  final _client = http.Client();
  final _secureStorage = const FlutterSecureStorage();
  Timer? _keepAlive;
  bool _connected = false;
  static const _savedAddressKey = 'companion.bridge.address';
  static const _savedPinKey = 'companion.bridge.pin';
  List<Map<String, dynamic>> _keys = [];
  String? _error;
  bool _connecting = false;

  @override
  void dispose() {
    _keepAlive?.cancel();
    _addressController.dispose();
    _pinController.dispose();
    _client.close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _restorePairing();
  }

  Future<void> _restorePairing() async {
    final address = await _secureStorage.read(key: _savedAddressKey);
    final pin = await _secureStorage.read(key: _savedPinKey);
    if (!mounted || address == null || pin == null) return;
    _addressController.text = address;
    _pinController.text = pin;
    await _connect();
  }

  void _startKeepAlive() {
    _keepAlive?.cancel();
    _keepAlive = Timer.periodic(const Duration(seconds: 15), (_) async {
      try {
        final active =
            context.read<SubscriptionService>().hasActiveSubscription;
        final response = await _request('/status');
        if (!mounted) return;
        final connected = response.statusCode == 200 &&
            (jsonDecode(response.body) as Map<String, dynamic>)['status'] ==
                'unlocked';
        if (_connected != connected) setState(() => _connected = connected);
        if (connected && _keys.isEmpty) await _connect();
        if (connected) {
          await _client
              .post(
                _endpoint('/subscription'),
                headers: {
                  'Authorization': 'Bearer ${_pinController.text.trim()}',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode({'active': active}),
              )
              .timeout(const Duration(seconds: 8));
        }
      } catch (_) {
        if (mounted && _connected) setState(() => _connected = false);
      }
    });
  }

  Uri _endpoint(String path) {
    var address = _addressController.text.trim();
    if (address.isEmpty) {
      throw const FormatException('Enter the Windows PC address.');
    }
    if (!address.contains('://')) {
      address = 'http://$address';
    }
    final base = Uri.parse(address);
    if (base.host.isEmpty ||
        (base.scheme != 'http' && base.scheme != 'https')) {
      throw const FormatException(
          'Enter a valid address, such as 192.168.1.20.');
    }
    final port = base.hasPort ? base.port : 41233;
    return Uri(scheme: base.scheme, host: base.host, port: port, path: path);
  }

  Future<http.Response> _request(String path) =>
      _client.get(_endpoint(path), headers: {
        'Authorization': 'Bearer ${_pinController.text.trim()}',
      }).timeout(const Duration(seconds: 8));

  Future<void> _connect() async {
    final active = context.read<SubscriptionService>().hasActiveSubscription;
    setState(() {
      _connecting = true;
      _error = null;
      _keys = [];
    });
    try {
      final status = await _request('/status');
      if (status.statusCode != 200) {
        throw Exception(
            'Connection rejected (${status.statusCode}). Check the PIN.');
      }
      final statusData = jsonDecode(status.body) as Map<String, dynamic>;
      if (statusData['status'] != 'unlocked') {
        throw Exception('Unlock the Windows vault first.');
      }
      final response = await _request('/keys');
      if (response.statusCode != 200) {
        throw Exception('Could not load keys (${response.statusCode}).');
      }
      final decoded = jsonDecode(response.body) as List<dynamic>;
      await _client
          .post(
            _endpoint('/subscription'),
            headers: {
              'Authorization': 'Bearer ${_pinController.text.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'active': active}),
          )
          .timeout(const Duration(seconds: 8));
      await _secureStorage.write(
          key: _savedAddressKey, value: _addressController.text.trim());
      await _secureStorage.write(
          key: _savedPinKey, value: _pinController.text.trim());
      setState(() {
        _keys = decoded.cast<Map<String, dynamic>>();
        _connected = true;
      });
      _startKeepAlive();
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _copyKey(Map<String, dynamic> key) async {
    try {
      final response =
          await _request('/keys/${Uri.encodeComponent(key['id'].toString())}');
      if (response.statusCode != 200) {
        throw Exception(
            'Could not retrieve this key (${response.statusCode}).');
      }
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      await Clipboard.setData(
          ClipboardData(text: payload['keyValue'] as String));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${key['name']} copied from Windows vault')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Connect to Windows vault'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                    'Pair once using the Windows PC local IP address and bridge PIN. Pairing is saved securely and reconnects automatically when both devices are available on the same trusted network. This connection uses HTTP.',
                    style: TextStyle(fontSize: 12, color: Colors.white70)),
                const SizedBox(height: 12),
                TextField(
                    controller: _addressController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'Windows address',
                        hintText: '192.168.1.20')),
                const SizedBox(height: 8),
                TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: '6-digit PIN', counterText: '')),
                const SizedBox(height: 8),
                FilledButton.icon(
                    onPressed: _connecting ? null : _connect,
                    icon: _connecting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.link),
                    label: Text(_connecting ? 'Connecting…' : 'Connect')),
                const SizedBox(height: 6),
                Text(
                    _connected
                        ? 'Connected · automatic reconnect enabled'
                        : 'Disconnected · will reconnect when available',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11,
                        color:
                            _connected ? Colors.greenAccent : Colors.white60)),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!,
                      style: const TextStyle(
                          color: Colors.redAccent, fontSize: 12)),
                ],
                if (_keys.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('${_keys.length} keys available',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  for (final key in _keys)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(key['name']?.toString() ?? 'Unnamed key'),
                      subtitle: Text(
                          '${key['service'] ?? 'Other'} · ${key['environment'] ?? 'prod'}  ${key['preview'] ?? ''}'),
                      trailing: IconButton(
                          tooltip: 'Copy from Windows vault',
                          icon: const Icon(Icons.copy),
                          onPressed: () => _copyKey(key)),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      );
}
