import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/vault.dart';
import '../../providers/vault_provider.dart';

class AddFolderDialog extends StatefulWidget {
  final VaultFolder? existingFolder;

  const AddFolderDialog({super.key, this.existingFolder});

  @override
  State<AddFolderDialog> createState() => _AddFolderDialogState();
}

class _AddFolderDialogState extends State<AddFolderDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late String _selectedColor;

  final List<String> _colors = [
    '#f44336', '#e91e63', '#9c27b0', '#673ab7', '#3f51b5',
    '#2196f3', '#03a9f4', '#00bcd4', '#009688', '#4caf50',
    '#8bc34a', '#cddc39', '#ffeb3b', '#ffc107', '#ff9800',
    '#ff5722', '#795548', '#9e9e9e', '#607d8b', '#000000'
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingFolder?.name ?? '');
    _selectedColor = widget.existingFolder?.color ?? '#2196f3';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Color _colorFromHex(String hexColor) {
    hexColor = hexColor.toUpperCase().replaceAll('#', '');
    if (hexColor.length == 6) {
      hexColor = 'FF$hexColor';
    }
    return Color(int.parse(hexColor, radix: 16));
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final provider = context.read<VaultProvider>();
      
      if (widget.existingFolder != null) {
        final updated = VaultFolder(
          id: widget.existingFolder!.id,
          name: _nameController.text.trim(),
          color: _selectedColor,
        );
        provider.updateFolder(updated);
      } else {
        final newFolder = VaultFolder(
          name: _nameController.text.trim(),
          color: _selectedColor,
        );
        provider.addFolder(newFolder);
      }
      
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existingFolder == null ? 'New Folder' : 'Edit Folder'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Folder Name',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter a name';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text('Color', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _colors.map((cHex) {
                  final color = _colorFromHex(cHex);
                  final isSelected = cHex == _selectedColor;
                  return InkWell(
                    onTap: () => setState(() => _selectedColor = cHex),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                        boxShadow: isSelected
                            ? [const BoxShadow(color: Colors.white24, blurRadius: 4, spreadRadius: 1)]
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.existingFolder != null)
          TextButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Folder'),
                  content: Text('Delete "${widget.existingFolder!.name}"? Keys inside will not be deleted, but will lose their folder association.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () {
                        context.read<VaultProvider>().deleteFolder(widget.existingFolder!.id);
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
