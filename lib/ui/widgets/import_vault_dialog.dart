import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/vault_provider.dart';

class ImportVaultDialog extends StatefulWidget {
  const ImportVaultDialog({super.key});

  @override
  State<ImportVaultDialog> createState() => _ImportVaultDialogState();
}

class _ImportVaultDialogState extends State<ImportVaultDialog> {
  final _passwordController = TextEditingController();
  PlatformFile? _selectedFile;
  String? _fileContent;
  bool _merge = true;
  bool _obscure = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        String content = '';
        if (file.bytes != null) {
          content = String.fromCharCodes(file.bytes!);
        } else if (file.path != null) {
          content = await File(file.path!).readAsString();
        }

        setState(() {
          _selectedFile = file;
          _fileContent = content;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to read file: ${e.toString()}');
    }
  }

  void _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text == null || data!.text!.trim().isEmpty) {
        setState(() => _errorMessage = 'Clipboard is empty.');
        return;
      }
      final text = data.text!.trim();
      if (!text.contains('ds_api_saver')) {
        setState(() => _errorMessage = 'Clipboard content is not a valid D\'s API Saver backup.');
        return;
      }
      setState(() {
        _fileContent = text;
        _selectedFile = PlatformFile(name: 'Pasted from Clipboard', size: text.length);
        _errorMessage = null;
      });
    } catch (e) {
      setState(() => _errorMessage = 'Failed to paste: ${e.toString()}');
    }
  }

  void _import() async {
    if (_fileContent == null) {
      setState(() => _errorMessage = 'Please select a backup file first.');
      return;
    }

    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _errorMessage = 'Please enter the backup password.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      final provider = context.read<VaultProvider>();
      final importedCount = await provider.importVault(
        _fileContent!,
        password,
        merge: _merge,
      );

      nav.pop(); // Close dialog
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Successfully imported $importedCount API keys!'),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.file_download_outlined, color: Colors.tealAccent),
          SizedBox(width: 10),
          Text('Import Encrypted Vault'),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select an encrypted backup file (.json / .enc) to restore your keys.',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
              const SizedBox(height: 16),

              // File Picker Button / Selected Info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E28),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedFile != null ? Icons.check_circle : Icons.upload_file,
                      color: _selectedFile != null ? Colors.tealAccent : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedFile != null
                            ? _selectedFile!.name
                            : 'No file selected',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _selectedFile != null ? FontWeight.bold : FontWeight.normal,
                          color: _selectedFile != null ? Colors.white : Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: _pickFile,
                      child: Text(_selectedFile != null ? 'Change' : 'Browse'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.paste_outlined, size: 20, color: Colors.tealAccent),
                      tooltip: 'Paste Backup Code',
                      onPressed: _pasteFromClipboard,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Password field
              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Backup Decryption Password',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Import Strategy Choice
              const Text('Import Mode:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Merge'),
                      icon: Icon(Icons.call_merge, size: 16),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Replace All'),
                      icon: Icon(Icons.restore, size: 16),
                    ),
                  ],
                  selected: {_merge},
                  onSelectionChanged: (newSelection) {
                    setState(() => _merge = newSelection.first);
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _merge
                    ? '• Keeps current keys, updates matches, and imports new ones.'
                    : '• Replaces all existing keys with keys from this backup.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _import,
          child: _isLoading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Decrypt & Restore'),
        ),
      ],
    );
  }
}
