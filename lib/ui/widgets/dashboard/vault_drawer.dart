import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/vault_provider.dart';
import '../../../providers/settings_provider.dart';
import '../add_folder_dialog.dart';
import '../legal_dialog.dart';

class VaultDrawer extends StatelessWidget {
  final bool filterFavoritesOnly;
  final String? selectedFolderId;
  final String? selectedTag;
  final ValueChanged<void> onSelectAll;
  final ValueChanged<void> onSelectFavorites;
  final ValueChanged<String> onSelectFolder;
  final ValueChanged<String> onSelectTag;
  final VoidCallback onCreateVault;

  const VaultDrawer({
    super.key,
    required this.filterFavoritesOnly,
    required this.selectedFolderId,
    required this.selectedTag,
    required this.onSelectAll,
    required this.onSelectFavorites,
    required this.onSelectFolder,
    required this.onSelectTag,
    required this.onCreateVault,
  });

  void _closeDrawerIfOpen(BuildContext context) {
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final settings = context.watch<SettingsProvider>();
    final vaults = settings.availableVaults;
    final activeVaultId = vaults.any((v) => v['id'] == provider.activeVaultId)
        ? provider.activeVaultId
        : (vaults.isNotEmpty ? vaults.first['id'] : 'default');

    final folders = provider.vault?.folders ?? [];
    final allKeys = provider.vault?.keys ?? [];

    // Extract unique tags
    final Set<String> uniqueTags = {};
    for (var key in allKeys) {
      uniqueTags.addAll(key.tags);
    }
    final tags = uniqueTags.toList()..sort();

    final isAllSelected = !filterFavoritesOnly && selectedFolderId == null && selectedTag == null;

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
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 1.2,
                  ),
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
                          _closeDrawerIfOpen(context);
                          onCreateVault();
                        } else if (val != null && val != activeVaultId) {
                          _closeDrawerIfOpen(context);
                          settings.setActiveVaultId(val);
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
                  selected: isAllSelected,
                  selectedTileColor: Colors.white10,
                  onTap: () {
                    onSelectAll(null);
                    _closeDrawerIfOpen(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: const Text('Favorites & Widget', style: TextStyle(fontWeight: FontWeight.bold)),
                  selected: filterFavoritesOnly,
                  selectedTileColor: Colors.amber.withValues(alpha: 0.15),
                  onTap: () {
                    onSelectFavorites(null);
                    _closeDrawerIfOpen(context);
                  },
                ),
                const Divider(color: Colors.white10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'FOLDERS',
                        style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                      ),
                      InkWell(
                        onTap: () {
                          showDialog(context: context, builder: (_) => const AddFolderDialog());
                        },
                        child: const Icon(Icons.add, size: 16, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                ...folders.map((f) {
                  final colorHex = f.color.replaceAll('#', 'FF');
                  final color = Color(int.parse(colorHex, radix: 16));
                  final isSelected = !filterFavoritesOnly && selectedFolderId == f.id;

                  return ListTile(
                    leading: Icon(Icons.folder, color: color),
                    title: Text(f.name),
                    selected: isSelected,
                    selectedTileColor: color.withValues(alpha: 0.1),
                    onTap: () {
                      onSelectFolder(f.id);
                      _closeDrawerIfOpen(context);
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
                    child: Text(
                      'TAGS',
                      style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                    ),
                  ),
                  ...tags.map((t) => ListTile(
                        leading: const Icon(Icons.tag, color: Colors.grey, size: 18),
                        title: Text(t),
                        dense: true,
                        selected: selectedTag == t,
                        selectedTileColor: Colors.white10,
                        onTap: () {
                          onSelectTag(t);
                          _closeDrawerIfOpen(context);
                        },
                      )),
                ],
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          ListTile(
            dense: true,
            leading: const Icon(Icons.shield_outlined, color: Colors.grey, size: 20),
            title: const Text('Terms & Privacy', style: TextStyle(fontSize: 13, color: Colors.grey)),
            onTap: () {
              _closeDrawerIfOpen(context);
              LegalDialog.show(context);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
