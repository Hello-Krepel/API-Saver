import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../providers/settings_provider.dart';
import '../legal_dialog.dart';

class DashboardSettingsDialog extends StatefulWidget {
  const DashboardSettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const DashboardSettingsDialog(),
    );
  }

  @override
  State<DashboardSettingsDialog> createState() =>
      _DashboardSettingsDialogState();
}

class _DashboardSettingsDialogState extends State<DashboardSettingsDialog> {
  late int _autoLockMinutes;
  late bool _clearClipboard;
  late int _deadManSwitchDays;
  late bool _bridgeEnabled;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final settings = context.read<SettingsProvider>();
      _autoLockMinutes = settings.autoLockMinutes;
      _clearClipboard = settings.clearClipboardAfter30s;
      _deadManSwitchDays = settings.deadManSwitchDays;
      _bridgeEnabled = settings.isBrowserBridgeEnabled;
      _initialized = true;
    }
  }

  Future<void> _saveSettings(
      BuildContext context, SettingsProvider settings) async {
    await settings.setAutoLockMinutes(_autoLockMinutes);
    await settings.setClearClipboardAfter30s(_clearClipboard);
    await settings.setDeadManSwitchDays(_deadManSwitchDays);
    await settings.setBrowserBridgeEnabled(_bridgeEnabled);

    if (context.mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline,
                  color: Colors.tealAccent, size: 20),
              SizedBox(width: 8),
              Text('Settings saved successfully!'),
            ],
          ),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.settings, color: Colors.tealAccent),
          SizedBox(width: 8),
          Text('Settings'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Auto-Lock Timeout',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Automatically lock the vault after a period of inactivity.',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _autoLockMinutes,
              decoration: InputDecoration(
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Never')),
                DropdownMenuItem(value: 1, child: Text('1 Minute')),
                DropdownMenuItem(value: 5, child: Text('5 Minutes')),
                DropdownMenuItem(value: 15, child: Text('15 Minutes')),
                DropdownMenuItem(value: 30, child: Text('30 Minutes')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => _autoLockMinutes = val);
                }
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Clear Clipboard'),
              subtitle: const Text(
                'Automatically clear clipboard after 30 seconds',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              contentPadding: EdgeInsets.zero,
              value: _clearClipboard,
              onChanged: (val) => setState(() => _clearClipboard = val),
              activeThumbColor: Colors.tealAccent,
            ),
            const SizedBox(height: 16),
            const Text('Dead-man Switch',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Permanently wipe the vault if not unlocked for this duration.',
              style: TextStyle(fontSize: 12, color: Colors.redAccent),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _deadManSwitchDays,
              decoration: InputDecoration(
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Disabled')),
                DropdownMenuItem(value: 30, child: Text('30 Days')),
                DropdownMenuItem(value: 60, child: Text('60 Days')),
                DropdownMenuItem(value: 90, child: Text('90 Days')),
                DropdownMenuItem(value: 180, child: Text('180 Days')),
                DropdownMenuItem(value: 365, child: Text('365 Days')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => _deadManSwitchDays = val);
                }
              },
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            const Text('Browser Extension Bridge',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Exposes a secure local API on port 41233 for a companion browser extension to fetch keys.',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Enable Bridge'),
              subtitle: Text(
                _bridgeEnabled
                    ? 'Active on http://127.0.0.1:41233'
                    : 'Disabled',
                style: TextStyle(
                  fontSize: 12,
                  color: _bridgeEnabled ? Colors.tealAccent : Colors.grey,
                ),
              ),
              contentPadding: EdgeInsets.zero,
              value: _bridgeEnabled,
              onChanged: (val) {
                setState(() => _bridgeEnabled = val);
                settings.setBrowserBridgeEnabled(val);
              },
              activeThumbColor: Colors.tealAccent,
            ),
            if (_bridgeEnabled) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: Colors.tealAccent.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '6-Digit Companion PIN (Recommended)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            settings.browserPairingPin.length == 6
                                ? '${settings.browserPairingPin.substring(0, 3)} ${settings.browserPairingPin.substring(3)}'
                                : settings.browserPairingPin,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4,
                              color: Colors.tealAccent,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy,
                              size: 20, color: Colors.tealAccent),
                          tooltip: 'Copy 6-digit PIN',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                                text: settings.browserPairingPin));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Pairing PIN copied to clipboard!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh,
                              size: 20, color: Colors.white70),
                          tooltip: 'Generate new 6-digit PIN',
                          onPressed: () => settings.regeneratePairingPin(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white24, height: 1),
                    const SizedBox(height: 10),
                    const Text(
                      '32-Character Access Token (Alternative)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            settings.browserPairingToken,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.tealAccent.withValues(alpha: 0.85),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy,
                              size: 18, color: Colors.tealAccent),
                          tooltip: 'Copy access token',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                                text: settings.browserPairingToken));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Access token copied to clipboard!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh,
                              size: 18, color: Colors.white70),
                          tooltip: 'Generate new access token',
                          onPressed: () => settings.regeneratePairingToken(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.devices_outlined,
                            size: 14, color: Colors.tealAccent),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Enter either the 6-digit PIN or access token into the browser extension.\n\nTip: For USB connection to PC, run in terminal:\nadb forward tcp:41233 tcp:41233',
                            style:
                                TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const Divider(),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.shield_outlined, color: Colors.tealAccent),
              title: const Text('Terms & Privacy Policy',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('View Terms of Service and Privacy Policy',
                  style: TextStyle(fontSize: 12, color: Colors.white70)),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () => LegalDialog.show(context),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.tealAccent,
            foregroundColor: Colors.black,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () => _saveSettings(context, settings),
          child: const Text('Save Settings',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
