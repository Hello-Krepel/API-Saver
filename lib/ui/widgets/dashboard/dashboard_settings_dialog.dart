import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../providers/settings_provider.dart';
import '../legal_dialog.dart';

class DashboardSettingsDialog extends StatelessWidget {
  const DashboardSettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const DashboardSettingsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.settings, color: Colors.grey),
              SizedBox(width: 8),
              Text('Settings'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Auto-Lock Timeout', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Automatically lock the vault after a period of inactivity.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: settings.autoLockMinutes,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      settings.setAutoLockMinutes(val);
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
                  value: settings.clearClipboardAfter30s,
                  onChanged: (val) => settings.setClearClipboardAfter30s(val),
                  activeThumbColor: Colors.tealAccent,
                ),
                const SizedBox(height: 16),
                const Text('Dead-man Switch', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Permanently wipe the vault if not unlocked for this duration.',
                  style: TextStyle(fontSize: 12, color: Colors.redAccent),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: settings.deadManSwitchDays,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      settings.setDeadManSwitchDays(val);
                    }
                  },
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),
                const Text('Browser Extension Bridge', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Exposes a secure local API on port 41233 for a companion browser extension to fetch keys.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Enable Bridge'),
                  subtitle: Text(
                    settings.isBrowserBridgeEnabled
                        ? 'Running on http://127.0.0.1:41233'
                        : 'Disabled',
                    style: TextStyle(
                      fontSize: 12,
                      color: settings.isBrowserBridgeEnabled ? Colors.tealAccent : Colors.grey,
                    ),
                  ),
                  contentPadding: EdgeInsets.zero,
                  value: settings.isBrowserBridgeEnabled,
                  onChanged: (val) => settings.setBrowserBridgeEnabled(val),
                  activeThumbColor: Colors.tealAccent,
                ),
                if (settings.isBrowserBridgeEnabled) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.deepPurpleAccent.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            settings.browserPairingToken,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: Colors.tealAccent,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 16),
                          tooltip: 'Copy Token',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: settings.browserPairingToken));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Pairing token copied!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 16),
                          tooltip: 'Regenerate Token',
                          onPressed: () => settings.regeneratePairingToken(),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shield_outlined, color: Colors.tealAccent),
                  title: const Text('Terms & Privacy Policy', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text('View Terms of Service and Privacy Policy', style: TextStyle(fontSize: 12, color: Colors.white70)),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => LegalDialog.show(context),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
