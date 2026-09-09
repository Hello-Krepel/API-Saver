import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import '../../core/clipboard_service.dart';
import '../../core/clipboard_scanner.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/settings_provider.dart';
import '../../providers/vault_provider.dart';
import '../../core/env_parser.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'dart:io';
import '../widgets/add_key_dialog.dart';
import '../widgets/add_folder_dialog.dart';
import '../widgets/export_vault_dialog.dart';
import '../widgets/import_vault_dialog.dart';
import '../widgets/import_confirmation_dialog.dart';
import 'key_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _revealedKeys = {};
  String _searchQuery = '';
  bool _filterExpiringOnly = false;
  bool _filterFavoritesOnly = false;
  bool _hasCheckedExpiry = false;
  bool _bannerDismissed = false;
  String? _selectedFolderId;
  String? _selectedTag;
  bool _isDragging = false;
  
  late StreamSubscription _intentStreamSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExpirations();
    });

    // Listen to media sharing incoming intents when app is in memory
    _intentStreamSubscription = ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
        _handleSharedText(value.first.path);
      }
    });

    // Handle intent when app is initially launched from closed state
    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
        _handleSharedText(value.first.path);
        ReceiveSharingIntent.instance.reset();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _intentStreamSubscription.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboardForKey();
    }
  }

  Future<void> _checkClipboardForKey() async {
    // Only check if we are authenticated and vault is loaded
    final provider = context.read<VaultProvider>();
    if (provider.vault == null) return;

    final detectedKey = await ClipboardScanner.scanClipboard();
    if (detectedKey != null && mounted) {
      // Check if key already exists in vault
      final existingKey = provider.vault?.keys.any((k) => k.keyValue == detectedKey) ?? false;
      if (!existingKey) {
        _showClipboardPrompt(detectedKey);
      }
    }
  }

  void _showClipboardPrompt(String key) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2A2A35),
        title: const Text('API Key Detected'),
        content: const Text(
          'We found an API key in your clipboard. Would you like to add it to your vault?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Ignore', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.tealAccent, foregroundColor: Colors.black),
            onPressed: () {
              Navigator.of(ctx).pop();
              showDialog(
                context: context,
                builder: (_) => AddKeyDialog(initialKeyValue: key),
              );
            },
            child: const Text('Add Key'),
          ),
        ],
      ),
    );
  }

  void _handleSharedText(String text) {
    showDialog(
      context: context,
      builder: (ctx) => AddKeyDialog(initialKeyValue: text),
    );
  }

  void _checkExpirations() {
    if (_hasCheckedExpiry || !mounted) return;
    final provider = context.read<VaultProvider>();
    final keys = provider.vault?.keys ?? [];
    final expiredKeys = keys.where((k) => k.isExpired).toList();
    final expiringSoonKeys = keys.where((k) => k.isExpiringSoon).toList();

    if (expiredKeys.isNotEmpty || expiringSoonKeys.isNotEmpty) {
      _hasCheckedExpiry = true;
      _showExpirationAlertModal(context, expiredKeys, expiringSoonKeys);
    }
  }

  void _showExpirationAlertModal(
    BuildContext context,
    List<dynamic> expiredKeys,
    List<dynamic> expiringSoonKeys,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 28),
              SizedBox(width: 10),
              Expanded(child: Text('Key Expiration Alert', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The following API keys in your vault have expired or will expire shortly. Review or rotate them to ensure continuous operation:',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  if (expiredKeys.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.error_outline, size: 16, color: Colors.redAccent),
                        const SizedBox(width: 6),
                        Text(
                          'Expired (${expiredKeys.length})',
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...expiredKeys.map((k) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(k.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text(k.expirationLabel, style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                            ],
                          ),
                        )),
                    const SizedBox(height: 12),
                  ],
                  if (expiringSoonKeys.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined, size: 16, color: Colors.amberAccent),
                        const SizedBox(width: 6),
                        Text(
                          'Expiring Soon (${expiringSoonKeys.length})',
                          style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...expiringSoonKeys.map((k) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(k.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text(k.expirationLabel, style: const TextStyle(color: Colors.amberAccent, fontSize: 11)),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade800),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() => _filterExpiringOnly = true);
              },
              child: const Text('Show These Keys', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _addKey() {
    showDialog(
      context: context,
      builder: (context) => const AddKeyDialog(),
    );
  }

  void _copyToClipboard(ApiKey key) async {
    final settings = context.read<SettingsProvider>();
    final vaultProvider = context.read<VaultProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    ClipboardService.copyToClipboard(key.keyValue, clearAfter30s: settings.clearClipboardAfter30s);
    
    // Log the action
    key.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'copied'));
    await vaultProvider.updateKey(key);

    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('Copied "${key.name}" to clipboard!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleReveal(String keyId) {
    setState(() {
      if (_revealedKeys.contains(keyId)) {
        _revealedKeys.remove(keyId);
      } else {
        _revealedKeys.add(keyId);
      }
    });
  }

  String _maskKey(String key) {
    if (key.length <= 8) {
      return '••••••••';
    }
    final prefix = key.substring(0, 3);
    final suffix = key.substring(key.length - 4);
    return '$prefix••••••••••••$suffix';
  }

  Color _getEnvColor(String env) {
    switch (env.toLowerCase()) {
      case 'prod':
      case 'production':
        return Colors.orangeAccent;
      case 'staging':
        return Colors.purpleAccent;
      case 'dev':
      case 'development':
        return Colors.blueAccent;
      case 'test':
        return Colors.tealAccent;
      default:
        return Colors.grey;
    }
  }

  void _showBiometricsDialog(BuildContext context, VaultProvider provider) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isEnabled = provider.isBiometricsEnabled;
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
                      final success = await provider.setBiometricsEnabled(val);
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
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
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
              content: Column(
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
                    subtitle: const Text('Automatically clear clipboard after 30 seconds', style: TextStyle(fontSize: 12, color: Colors.white70)),
                    contentPadding: EdgeInsets.zero,
                    value: settings.clearClipboardAfter30s,
                    onChanged: (val) {
                      settings.setClearClipboardAfter30s(val);
                    },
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
                      settings.isBrowserBridgeEnabled ? 'Running on http://127.0.0.1:41233' : 'Disabled',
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
                  if (settings.isBrowserBridgeEnabled) ...([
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
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.tealAccent),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 16),
                            tooltip: 'Copy Token',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: settings.browserPairingToken));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Pairing token copied!'), duration: Duration(seconds: 2)),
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
                  ]),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCreateVaultDialog(BuildContext context) {
    final nameController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Create New Vault'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter a name for your new vault. You will be prompted to set its master password on the next screen.', style: TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Vault Name',
                  hintText: 'e.g., Work Vault',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                
                final settings = context.read<SettingsProvider>();
                final provider = context.read<VaultProvider>();
                
                final id = 'vault_${DateTime.now().millisecondsSinceEpoch}';
                await settings.addVault(id, name);
                
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                provider.switchVault(id);
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDrawer(BuildContext context, VaultProvider provider) {
    final settings = context.watch<SettingsProvider>();
    final vaults = settings.availableVaults;
    final activeVaultId = settings.activeVaultId;

    final folders = provider.vault?.folders ?? [];
    final allKeys = provider.vault?.keys ?? [];
    
    // Extract unique tags
    final Set<String> uniqueTags = {};
    for (var key in allKeys) {
      uniqueTags.addAll(key.tags);
    }
    final tags = uniqueTags.toList()..sort();

    return Drawer(
      backgroundColor: const Color(0xFF16161E),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 50, bottom: 10, left: 16, right: 16),
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VAULT',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: activeVaultId,
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.tealAccent),
                      dropdownColor: const Color(0xFF1E1E28),
                      items: [
                        ...vaults.map((v) => DropdownMenuItem(
                              value: v['id'],
                              child: Text(v['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                            )),
                        const DropdownMenuItem(
                          value: 'create_new',
                          child: Row(
                            children: [
                              Icon(Icons.add, size: 16, color: Colors.tealAccent),
                              SizedBox(width: 8),
                              Text('Create New Vault...', style: TextStyle(color: Colors.tealAccent)),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val == 'create_new') {
                          // Handle creation
                          Navigator.pop(context);
                          _showCreateVaultDialog(context);
                        } else if (val != null && val != activeVaultId) {
                          provider.switchVault(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ListTile(
                  leading: const Icon(Icons.all_inclusive, color: Colors.white),
                  title: const Text('All Keys', style: TextStyle(fontWeight: FontWeight.bold)),
                  selected: !_filterFavoritesOnly && _selectedFolderId == null && _selectedTag == null,
                  selectedTileColor: Colors.white10,
                  onTap: () {
                    setState(() {
                      _filterFavoritesOnly = false;
                      _selectedFolderId = null;
                      _selectedTag = null;
                    });
                    if (MediaQuery.of(context).size.width < 800) Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: const Text('Favorites & Widget', style: TextStyle(fontWeight: FontWeight.bold)),
                  selected: _filterFavoritesOnly,
                  selectedTileColor: Colors.amber.withValues(alpha: 0.15),
                  onTap: () {
                    setState(() {
                      _filterFavoritesOnly = true;
                      _selectedFolderId = null;
                      _selectedTag = null;
                    });
                    if (MediaQuery.of(context).size.width < 800) Navigator.pop(context);
                  },
                ),
                const Divider(color: Colors.white10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('FOLDERS', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                      InkWell(
                        onTap: () {
                          showDialog(context: context, builder: (_) => const AddFolderDialog());
                        },
                        child: const Icon(Icons.add, size: 16, color: Colors.grey),
                      )
                    ],
                  ),
                ),
                ...folders.map((f) {
                  final colorHex = f.color.replaceAll('#', 'FF');
                  final color = Color(int.parse(colorHex, radix: 16));
                  return ListTile(
                    leading: Icon(Icons.folder, color: color),
                    title: Text(f.name),
                    selected: !_filterFavoritesOnly && _selectedFolderId == f.id,
                    selectedTileColor: color.withValues(alpha: 0.1),
                    onTap: () {
                      setState(() {
                        _filterFavoritesOnly = false;
                        _selectedFolderId = f.id;
                        _selectedTag = null;
                      });
                      if (MediaQuery.of(context).size.width < 800) Navigator.pop(context);
                    },
                    onLongPress: () {
                      showDialog(context: context, builder: (_) => AddFolderDialog(existingFolder: f));
                    },
                  );
                }),
                if (tags.isNotEmpty) ...[
                  const Divider(color: Colors.white10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('TAGS', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                  ...tags.map((t) => ListTile(
                    leading: const Icon(Icons.tag, color: Colors.grey, size: 18),
                    title: Text(t),
                    dense: true,
                    selected: _selectedTag == t,
                    selectedTileColor: Colors.white10,
                    onTap: () {
                      setState(() {
                        _selectedTag = t;
                        _selectedFolderId = null;
                      });
                      if (MediaQuery.of(context).size.width < 800) Navigator.pop(context);
                    },
                  )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final allKeys = provider.vault?.keys ?? [];

    final expiredCount = allKeys.where((k) => k.isExpired).length;
    final expiringSoonCount = allKeys.where((k) => k.isExpiringSoon).length;

    final filteredKeys = allKeys.where((k) {
      if (_filterFavoritesOnly && !k.isFavorite) return false;
      if (_filterExpiringOnly && !k.isExpired && !k.isExpiringSoon) return false;
      if (_selectedFolderId != null && k.folderId != _selectedFolderId) return false;
      if (_selectedTag != null && !k.tags.contains(_selectedTag)) return false;
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return k.name.toLowerCase().contains(query) ||
          k.service.toLowerCase().contains(query) ||
          k.environment.toLowerCase().contains(query) ||
          k.notes.toLowerCase().contains(query);
    }).toList();

    final isDesktop = MediaQuery.of(context).size.width >= 800;
    
    Widget mainContent = Column(
      children: [
        // Search Box if there are keys
          if (allKeys.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search keys by name, service, env...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFF1E1E28),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

          // Expiry Warning Banner
          if (!_bannerDismissed && (expiredCount > 0 || expiringSoonCount > 0))
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: expiredCount > 0
                    ? Colors.redAccent.withValues(alpha: 0.12)
                    : Colors.amberAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: expiredCount > 0
                      ? Colors.redAccent.withValues(alpha: 0.4)
                      : Colors.amberAccent.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    expiredCount > 0 ? Icons.error_outline : Icons.warning_amber_rounded,
                    color: expiredCount > 0 ? Colors.redAccent : Colors.amberAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      [
                        if (expiredCount > 0) '$expiredCount key${expiredCount == 1 ? "" : "s"} expired',
                        if (expiringSoonCount > 0) '$expiringSoonCount expiring soon',
                      ].join(', '),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: expiredCount > 0 ? Colors.redAccent : Colors.amberAccent,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => setState(() => _filterExpiringOnly = !_filterExpiringOnly),
                    child: Text(
                      _filterExpiringOnly ? 'Show All' : 'Filter',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: expiredCount > 0 ? Colors.redAccent : Colors.amberAccent,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                    tooltip: 'Dismiss',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                    onPressed: () => setState(() => _bannerDismissed = true),
                  ),
                ],
              ),
            ),

          Expanded(
            child: allKeys.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.deepPurpleAccent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.key, size: 64, color: Colors.deepPurpleAccent),
                        ),
                        const SizedBox(height: 20),
                        const Text('No API keys yet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(
                          'Keep all your AI and service keys secure and offline.',
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                          onPressed: _addKey,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Your First Key'),
                        ),
                      ],
                    ),
                  )
                : filteredKeys.isEmpty
                    ? Center(
                        child: Text(
                          'No keys match "$_searchQuery"',
                          style: const TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredKeys.length,
                        itemBuilder: (context, index) {
                          final key = filteredKeys[index];
                          final isRevealed = _revealedKeys.contains(key.id);
                          final envColor = _getEnvColor(key.environment);

                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Colors.white10),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                // Navigate to dedicated KeyDetailScreen
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => KeyDetailScreen(keyId: key.id),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                          child: Text(
                                            key.service.isNotEmpty ? key.service[0].toUpperCase() : '?',
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                key.name,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                key.service,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey.shade400,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: envColor.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: envColor.withValues(alpha: 0.4)),
                                          ),
                                          child: Text(
                                            key.environment.toUpperCase(),
                                            style: TextStyle(
                                              color: envColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        if (key.isExpired) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.redAccent.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.error_outline, size: 11, color: Colors.redAccent),
                                                SizedBox(width: 3),
                                                Text(
                                                  'EXPIRED',
                                                  style: TextStyle(
                                                    color: Colors.redAccent,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ] else if (key.isExpiringSoon) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.amberAccent.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.timer_outlined, size: 11, color: Colors.amberAccent),
                                                const SizedBox(width: 3),
                                                Text(
                                                  key.daysUntilExpiration == 0
                                                      ? 'EXP TODAY'
                                                      : 'EXP: ${key.daysUntilExpiration}D',
                                                  style: const TextStyle(
                                                    color: Colors.amberAccent,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF16161E),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              isRevealed ? key.keyValue : _maskKey(key.keyValue),
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 13,
                                                color: isRevealed ? Colors.greenAccent : Colors.grey.shade300,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              isRevealed ? Icons.visibility_off : Icons.visibility,
                                              size: 18,
                                              color: Colors.grey,
                                            ),
                                            tooltip: isRevealed ? 'Hide' : 'Reveal',
                                            onPressed: () => _toggleReveal(key.id),
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(6),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            icon: Icon(
                                              key.isFavorite ? Icons.star : Icons.star_border,
                                              size: 18,
                                              color: key.isFavorite ? Colors.amber : Colors.grey,
                                            ),
                                            tooltip: key.isFavorite ? 'Remove from Widget/Favorites' : 'Add to Widget/Favorites',
                                            onPressed: () => provider.toggleFavorite(key.id),
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(6),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            icon: const Icon(Icons.copy, size: 18, color: Colors.tealAccent),
                                            tooltip: 'Copy API Key',
                                            onPressed: () => _copyToClipboard(key),
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(6),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (key.notes.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        key.notes,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      );

    return DropTarget(
      onDragEntered: (details) => setState(() => _isDragging = true),
      onDragExited: (details) => setState(() => _isDragging = false),
      onDragDone: (details) async {
        setState(() => _isDragging = false);
        if (details.files.isEmpty) return;
        
        final provider = context.read<VaultProvider>();
        final existingValues = provider.vault?.keys.map((k) => k.keyValue).toSet() ?? {};
        
        final file = File(details.files.first.path);
        final content = await file.readAsString();
        var keys = EnvParser.parseEnv(content);
        
        keys = keys.where((k) => !existingValues.contains(k.keyValue)).toList();
        
        if (!context.mounted) return;
        if (keys.isNotEmpty) {
          showDialog(
            context: context,
            builder: (_) => ImportConfirmationDialog(parsedKeys: keys),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No new API keys found in the dropped file.')),
          );
        }
      },
      child: Stack(
        children: [
          Scaffold(
      appBar: AppBar(
        title: const Text("D's API Saver", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (provider.isBiometricsSupported)
            IconButton(
              icon: Icon(
                Icons.fingerprint,
                color: provider.isBiometricsEnabled ? Colors.tealAccent : Colors.grey,
              ),
              tooltip: provider.isBiometricsEnabled ? 'Biometrics Enabled' : 'Enable Biometrics',
              onPressed: () => _showBiometricsDialog(context, provider),
            ),
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: 'Export Vault',
            onPressed: () {
              showDialog(context: context, builder: (_) => const ExportVaultDialog());
            },
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Import Vault',
            onPressed: () {
              showDialog(context: context, builder: (_) => const ImportVaultDialog());
            },
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Lock Vault',
            onPressed: () {
              provider.lockVault();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => _showSettingsDialog(context),
          ),
        ],
      ),
      drawer: isDesktop ? null : _buildDrawer(context, provider),
      body: isDesktop 
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 250, child: _buildDrawer(context, provider)),
                Expanded(child: mainContent),
              ],
            )
          : mainContent,
      floatingActionButton: allKeys.isNotEmpty
          ? FloatingActionButton(
              onPressed: _addKey,
              child: const Icon(Icons.add),
            )
          : null,
    ),
    if (_isDragging)
      Container(
        color: Colors.deepPurpleAccent.withValues(alpha: 0.2),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.file_download_outlined, size: 100, color: Colors.white),
              SizedBox(height: 16),
              Text('Drop .env file to import', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, decoration: TextDecoration.none)),
            ],
          ),
        ),
      ),
    ],
      ),
    );
  }
}
