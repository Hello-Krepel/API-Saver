import 'package:flutter/material.dart';
import '../../../providers/vault_provider.dart';

class BiometricsDialog extends StatelessWidget {
  final VaultProvider vaultProvider;

  const BiometricsDialog({super.key, required this.vaultProvider});

  static Future<void> show(BuildContext context, VaultProvider provider) {
    return showDialog(
      context: context,
      builder: (_) => BiometricsDialog(vaultProvider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBio = vaultProvider.hasHardwareBiometrics;
    final title = hasBio ? 'Biometric Security' : 'Device Security Unlock';
    final icon = hasBio ? Icons.fingerprint : Icons.security;
    final description = hasBio
        ? 'Use your fingerprint or face recognition to unlock your vault quickly without typing your master password.'
        : 'Use your device security credentials (PIN, Pattern, or Password) to unlock your vault quickly.';
    final switchTitle = hasBio ? 'Biometric Unlock' : 'Device Security Unlock';

    return StatefulBuilder(
      builder: (ctx, setDialogState) {
        final isEnabled = vaultProvider.isBiometricsEnabled;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(icon, color: Colors.tealAccent),
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(switchTitle),
                subtitle: Text(
                  isEnabled ? 'Currently enabled' : 'Currently disabled',
                  style: TextStyle(
                    color: isEnabled ? Colors.tealAccent : Colors.grey,
                    fontSize: 12,
                  ),
                ),
                value: isEnabled,
                activeThumbColor: Colors.tealAccent,
                onChanged: (bool val) async {
                  final success = await vaultProvider.setBiometricsEnabled(val);
                  setDialogState(() {});
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          val
                              ? (success ? '$switchTitle enabled!' : 'Failed to enable.')
                              : '$switchTitle disabled.',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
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
