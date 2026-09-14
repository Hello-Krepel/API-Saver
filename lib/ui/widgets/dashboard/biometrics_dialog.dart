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
    return StatefulBuilder(
      builder: (ctx, setDialogState) {
        final isEnabled = vaultProvider.isBiometricsEnabled;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.fingerprint, color: Colors.tealAccent),
              SizedBox(width: 8),
              Text('Biometric Security'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Use your fingerprint or face recognition to unlock your vault quickly without typing your master password.',
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Biometric Unlock'),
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
                              ? (success ? 'Biometric unlock enabled!' : 'Failed to enable biometrics.')
                              : 'Biometric unlock disabled.',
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
