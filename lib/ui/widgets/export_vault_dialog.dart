import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/vault_provider.dart';

class ExportVaultDialog extends StatefulWidget {
  const ExportVaultDialog({super.key});

  @override
  State<ExportVaultDialog> createState() => _ExportVaultDialogState();
}

class _ExportVaultDialogState extends State<ExportVaultDialog> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _isExporting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _export() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isExporting = true);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      final exportPassword = _passwordController.text;
      final provider = context.read<VaultProvider>();
      final bundleString = await provider.exportVault(exportPassword);

      // Save to application documents / downloads directory
      Directory? targetDir;
      try {
        targetDir = await getDownloadsDirectory();
      } catch (_) {}
      targetDir ??= await getApplicationDocumentsDirectory();

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final fileName = 'ds_api_saver_backup_$timestamp.enc.json';
      final file = File('${targetDir.path}/$fileName');
      await file.writeAsString(bundleString);

      nav.pop(); // Close dialog

      // Attempt native share sheet
      bool sharedSuccessfully = false;
      try {
        final shareResult = await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/json')],
            subject: 'D\'s API Saver Encrypted Backup',
            text: 'Encrypted backup from D\'s API Saver. Protect this file with your password.',
          ),
        );
        sharedSuccessfully = shareResult.status != ShareResultStatus.unavailable;
      } catch (_) {
        sharedSuccessfully = false;
      }

      // Show outcome feedback
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            sharedSuccessfully
                ? 'Backup shared: $fileName'
                : 'Backup saved to: ${file.path}',
          ),
          action: SnackBarAction(
            label: 'Copy Code',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: bundleString));
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Backup code copied to clipboard!')),
              );
            },
          ),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _isExporting = false);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Export failed: ${e.toString()}'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.lock_clock_outlined, color: Colors.tealAccent),
          SizedBox(width: 10),
          Text('Export Encrypted Vault'),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Create a password for this backup file. You will need it when importing on another device.',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Backup Password',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Password required';
                  if (val.length < 4) return 'Must be at least 4 characters';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscure,
                decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val != _passwordController.text) return 'Passwords do not match';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isExporting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isExporting ? null : _export,
          icon: _isExporting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.share, size: 18),
          label: Text(_isExporting ? 'Encrypting...' : 'Export & Share'),
        ),
      ],
    );
  }
}
