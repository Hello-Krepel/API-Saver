import 'package:flutter/material.dart';
import '../../models/api_key.dart';
import '../../providers/vault_provider.dart';
import 'package:provider/provider.dart';

class ImportConfirmationDialog extends StatefulWidget {
  final List<ApiKey> parsedKeys;

  const ImportConfirmationDialog({super.key, required this.parsedKeys});

  @override
  State<ImportConfirmationDialog> createState() => _ImportConfirmationDialogState();
}

class _ImportConfirmationDialogState extends State<ImportConfirmationDialog> {
  late List<bool> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.generate(widget.parsedKeys.length, (index) => true);
  }

  void _importKeys() async {
    final provider = context.read<VaultProvider>();
    for (int i = 0; i < widget.parsedKeys.length; i++) {
      if (_selected[i]) {
        await provider.addKey(widget.parsedKeys[i]);
      }
    }
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import API Keys'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('We found the following API keys in the dropped file. Select the ones you want to import:'),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.parsedKeys.length,
                itemBuilder: (context, index) {
                  final key = widget.parsedKeys[index];
                  return CheckboxListTile(
                    value: _selected[index],
                    onChanged: (bool? val) {
                      setState(() {
                        _selected[index] = val ?? false;
                      });
                    },
                    title: Text(key.name),
                    subtitle: Text(key.service),
                    activeColor: Colors.deepPurpleAccent,
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selected.any((e) => e) ? _importKeys : null,
          child: const Text('Import Selected'),
        ),
      ],
    );
  }
}