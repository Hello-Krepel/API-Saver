import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../providers/settings_provider.dart';
import '../legal_dialog.dart';
import 'companion_bridge_client.dart';
import 'subscription_plan_card.dart';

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
      _bridgeEnabled = settings.isCompanionBridgeEnabled;
      _initialized = true;
    }
  }

  Future<void> _saveSettings(
      BuildContext context, SettingsProvider settings) async {
    await settings.setAutoLockMinutes(_autoLockMinutes);
    await settings.setClearClipboardAfter30s(_clearClipboard);
    await settings.setDeadManSwitchDays(_deadManSwitchDays);
    await settings.setCompanionBridgeEnabled(_bridgeEnabled);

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
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: math.min(screenSize.width - 24, 560),
        height: math.min(screenSize.height - 24, 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  const Icon(Icons.settings, color: Colors.tealAccent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Settings',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                    tooltip: 'Close settings',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Subscription',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const SubscriptionPlanCard(),
                    const SizedBox(height: 20),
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
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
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
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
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
                    const Text('Android ↔ Windows Bridge',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'Share keys between your Windows and Android apps over your local network. Keep both devices on the same Wi-Fi.',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    if (defaultTargetPlatform != TargetPlatform.android)
                      SwitchListTile(
                        title: const Text('Enable Bridge'),
                        subtitle: Text(
                          _bridgeEnabled
                              ? 'Bridge active on port 41233'
                              : 'Disabled',
                          style: TextStyle(
                            fontSize: 12,
                            color: _bridgeEnabled
                                ? Colors.tealAccent
                                : Colors.grey,
                          ),
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: _bridgeEnabled,
                        onChanged: (val) {
                          setState(() => _bridgeEnabled = val);
                          settings.setCompanionBridgeEnabled(val);
                        },
                        activeThumbColor: Colors.tealAccent,
                      ),
                    if (_bridgeEnabled &&
                        defaultTargetPlatform != TargetPlatform.android) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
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
                                    settings.companionPairingPin.length == 6
                                        ? '${settings.companionPairingPin.substring(0, 3)} ${settings.companionPairingPin.substring(3)}'
                                        : settings.companionPairingPin,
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
                                        text: settings.companionPairingPin));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Pairing PIN copied to clipboard!'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh,
                                      size: 20, color: Colors.white70),
                                  tooltip: 'Generate new 6-digit PIN',
                                  onPressed: () =>
                                      settings.regeneratePairingPin(),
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
                                    settings.companionPairingToken,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.tealAccent
                                          .withValues(alpha: 0.85),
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
                                        text: settings.companionPairingToken));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Access token copied to clipboard!'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh,
                                      size: 18, color: Colors.white70),
                                  tooltip: 'Generate new access token',
                                  onPressed: () =>
                                      settings.regeneratePairingToken(),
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
                                    'Connect from Android using the Windows PC local IP address and this PIN. For USB, run: adb reverse tcp:41233 tcp:41233',
                                    style: TextStyle(
                                        fontSize: 11, color: Colors.white70),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (defaultTargetPlatform == TargetPlatform.android) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.link),
                          label: const Text('Connect to Windows vault'),
                          onPressed: () =>
                              CompanionBridgeClientDialog.show(context),
                        ),
                      ),
                    ],
                    const Divider(),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shield_outlined,
                          color: Colors.tealAccent),
                      title: const Text('Terms & Privacy Policy',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text(
                          'View Terms of Service and Privacy Policy',
                          style:
                              TextStyle(fontSize: 12, color: Colors.white70)),
                      trailing:
                          const Icon(Icons.chevron_right, color: Colors.grey),
                      onTap: () => LegalDialog.show(context),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.grey)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.tealAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _saveSettings(context, settings),
                    child: const Text('Save Settings',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
