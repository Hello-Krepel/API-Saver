import 'dart:async';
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
  bool _obscurePassword = true;
  bool _enableBiometricsOnSetup = true;
  bool _hasAttemptedAutoBio = false;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDeadManSwitch();
      _checkWipedDueToLockout();
    });
  }

  void _checkWipedDueToLockout() {
    final provider = context.read<VaultProvider>();
    if (provider.wasWipedDueToLockout && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Vault Permanently Locked',
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: const Text(
            'For your security, this vault was permanently wiped because of 5 consecutive failed master password attempts.\n\nYou can now create a new master password to start fresh.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent),
              onPressed: () {
                provider.clearWipedDueToLockoutFlag();
                Navigator.of(ctx).pop();
              },
              child: const Text('Start Setup', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
    if (provider.hasVault && provider.isBiometricsEnabled && !_hasAttemptedAutoBio && !provider.isUnlocked && !provider.isLockedOut) {
      _hasAttemptedAutoBio = true;
      _unlockWithBiometrics();
    }
  }

  void _startLockoutCountdownIfNeeded(VaultProvider provider) {
    if (provider.isLockedOut) {
      if (_lockoutTimer == null || !_lockoutTimer!.isActive) {
        _lockoutTimer?.cancel();
        _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          if (!context.read<VaultProvider>().isLockedOut) {
            timer.cancel();
          }
          setState(() {});
        });
      }
    } else {
      _lockoutTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _passwordController.dispose();
    super.dispose();
  }

  void _unlockWithBiometrics() async {
    final provider = context.read<VaultProvider>();
    if (provider.isLockedOut) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Locked out. Please wait ${provider.remainingLockoutSeconds} seconds.')),
      );
      return;
    }

    setState(() => _isLoading = true);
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
    final provider = context.read<VaultProvider>();
    if (!isSetup && provider.isLockedOut) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Locked out. Please wait ${provider.remainingLockoutSeconds} seconds.')),
      );
      return;
    }

    final password = _passwordController.text;
    if (password.isEmpty) return;

    setState(() => _isLoading = true);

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
      _passwordController.clear();
      settingsProvider.updateLastUnlockTime();
    } else {
      _checkWipedDueToLockout();
      if (provider.errorMessage != null) {
        scaffoldMessenger.hideCurrentSnackBar();
        scaffoldMessenger.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF2A1B1B),
            content: Text(
              provider.errorMessage!,
              style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final settings = context.watch<SettingsProvider>();
    final isSetup = !provider.hasVault;
    final isLockedOut = provider.isLockedOut;
    
    _startLockoutCountdownIfNeeded(provider);

    final availableVaults = settings.availableVaults;
    final activeVaultName = availableVaults.firstWhere(
      (v) => v['id'] == provider.activeVaultId,
      orElse: () => {'name': 'Vault'},
    )['name'] ?? 'Vault';

    final hasBio = provider.hasHardwareBiometrics;
    final bioIcon = hasBio ? Icons.fingerprint : Icons.security;
    final bioButtonLabel = hasBio ? 'Unlock with Biometrics' : 'Unlock with Device Screen Lock';
    final bioSetupTitle = hasBio ? 'Enable Fingerprint / Face Unlock' : 'Enable Device Security (PIN / Pattern / Password)';

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Colors.white10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Brand Icon & Header
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.deepPurpleAccent.withValues(alpha: 0.3),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/icon/app_icon.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  isSetup ? Icons.lock_outline : Icons.lock,
                                  size: 52,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "D's API Saver",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.tealAccent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.3)),
                            ),
                            child: const Text(
                              'AES-256 ZERO-KNOWLEDGE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.tealAccent,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Vault Selector if multiple vaults exist
                    if (availableVaults.length > 1) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: availableVaults.any((v) => v['id'] == provider.activeVaultId)
                                ? provider.activeVaultId
                                : availableVaults.first['id'],
                            icon: const Icon(Icons.swap_horiz, color: Colors.tealAccent, size: 20),
                            dropdownColor: const Color(0xFF1E1E28),
                            items: availableVaults.map((v) {
                              return DropdownMenuItem<String>(
                                value: v['id'],
                                child: Row(
                                  children: [
                                    const Icon(Icons.folder_special_outlined, size: 16, color: Colors.tealAccent),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        v['name'] ?? 'Vault',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null && val != provider.activeVaultId) {
                                _passwordController.clear();
                                settings.setActiveVaultId(val);
                                provider.switchVault(val);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    Text(
                      isSetup ? 'Setup Master Password\n($activeVaultName)' : 'Unlock $activeVaultName',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSetup
                          ? 'This password encrypts your $activeVaultName. If you lose it, your data cannot be recovered.'
                          : 'Enter the master password for $activeVaultName.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),

                    if (isSetup) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.edit_note, color: Colors.amberAccent, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Important: Write your master password down on paper and store it safely offline. It cannot be recovered or reset.',
                                style: TextStyle(fontSize: 11, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Lockout countdown banner
                    if (isLockedOut) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_clock, color: Colors.redAccent, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lockout Active',
                                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Too many failed attempts. Try again in ${provider.remainingLockoutSeconds}s.',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      enabled: !isLockedOut && !_isLoading,
                      decoration: InputDecoration(
                        labelText: 'Master Password',
                        prefixIcon: const Icon(Icons.password, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility : Icons.visibility_off,
                            size: 20,
                            color: _obscurePassword ? Colors.white70 : Colors.tealAccent,
                          ),
                          tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        border: const OutlineInputBorder(),
                        helperText: (!isSetup && provider.failedAttempts > 0 && !isLockedOut)
                            ? '${provider.failedAttempts} failed attempt${provider.failedAttempts == 1 ? "" : "s"}'
                            : null,
                        helperStyle: const TextStyle(color: Colors.amberAccent),
                      ),
                      onSubmitted: isLockedOut ? null : (_) => _submit(context, isSetup),
                    ),

                    if (isSetup && provider.isBiometricsSupported) ...[
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _enableBiometricsOnSetup,
                        onChanged: (val) => setState(() => _enableBiometricsOnSetup = val ?? true),
                        title: Text(bioSetupTitle, style: const TextStyle(fontSize: 13)),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: (_isLoading || isLockedOut) ? null : () => _submit(context, isSetup),
                        child: _isLoading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(
                                isLockedOut
                                    ? 'Locked (${provider.remainingLockoutSeconds}s)'
                                    : (isSetup ? 'Create Vault' : 'Unlock Vault'),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),

                    if (!isSetup && provider.isBiometricsEnabled) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: Icon(bioIcon, color: Colors.tealAccent),
                          label: Text(bioButtonLabel),
                          onPressed: (_isLoading || isLockedOut) ? null : _unlockWithBiometrics,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
