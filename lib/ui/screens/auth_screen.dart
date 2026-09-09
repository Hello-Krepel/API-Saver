import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/vault_provider.dart';
import '../../providers/settings_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _enableBiometricsOnSetup = true;
  bool _hasAttemptedAutoBio = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDeadManSwitch();
    });
  }

  void _checkDeadManSwitch() async {
    final vaultProvider = context.read<VaultProvider>();
    if (!vaultProvider.hasVault) return;

    final settingsProvider = context.read<SettingsProvider>();
    final deadManSwitchDays = settingsProvider.deadManSwitchDays;
    final lastUnlock = settingsProvider.lastUnlockTimeEpoch;

    if (deadManSwitchDays > 0 && lastUnlock > 0) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final daysSinceLastUnlock = (now - lastUnlock) / (1000 * 60 * 60 * 24);
      
      if (daysSinceLastUnlock >= deadManSwitchDays) {
        await vaultProvider.wipeVault();
        await settingsProvider.updateLastUnlockTime(); // Reset to avoid loop
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: const Text('Vault Wiped', style: TextStyle(color: Colors.redAccent)),
              content: const Text('For your security, your vault has been permanently wiped because it was not unlocked for the configured Dead-man Switch period.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }
    }
    
    // If not wiped, proceed with auto-biometrics
    _checkAutoBiometrics();
  }

  void _checkAutoBiometrics() async {
    final provider = context.read<VaultProvider>();
    if (provider.hasVault && provider.isBiometricsEnabled && !_hasAttemptedAutoBio && !provider.isUnlocked) {
      _hasAttemptedAutoBio = true;
      _unlockWithBiometrics();
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _unlockWithBiometrics() async {
    setState(() => _isLoading = true);
    final provider = context.read<VaultProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final success = await provider.unlockWithBiometrics();
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      settingsProvider.updateLastUnlockTime();
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  void _submit(BuildContext context, bool isSetup) async {
    final password = _passwordController.text;
    if (password.isEmpty) return;

    setState(() => _isLoading = true);

    final provider = context.read<VaultProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    bool success;
    if (isSetup) {
      success = await provider.setupVault(password);
      if (success && _enableBiometricsOnSetup && provider.isBiometricsSupported) {
        await provider.setBiometricsEnabled(true, password: password);
      }
    } else {
      success = await provider.unlockVault(password);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      settingsProvider.updateLastUnlockTime();
    } else if (provider.errorMessage != null) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final settings = context.watch<SettingsProvider>();
    final isSetup = !provider.hasVault;
    
    final activeVaultName = settings.availableVaults.firstWhere(
      (v) => v['id'] == provider.activeVaultId,
      orElse: () => {'name': 'Vault'},
    )['name'];

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSetup ? Icons.lock_outline : Icons.lock,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isSetup ? 'Setup Master Password\n($activeVaultName)' : 'Unlock $activeVaultName',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSetup
                        ? 'This password encrypts your $activeVaultName. If you lose it, your data cannot be recovered.'
                        : 'Enter the master password for $activeVaultName.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Master Password',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _submit(context, isSetup),
                  ),

                  if (isSetup && provider.isBiometricsSupported) ...[
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _enableBiometricsOnSetup,
                      onChanged: (val) => setState(() => _enableBiometricsOnSetup = val ?? true),
                      title: const Text('Enable Fingerprint / Face Unlock', style: TextStyle(fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _submit(context, isSetup),
                      child: _isLoading
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(isSetup ? 'Create Vault' : 'Unlock Vault'),
                    ),
                  ),

                  if (!isSetup && provider.isBiometricsEnabled) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.fingerprint, color: Colors.tealAccent),
                        label: const Text('Unlock with Biometrics'),
                        onPressed: _isLoading ? null : _unlockWithBiometrics,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
