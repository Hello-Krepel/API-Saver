import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/vault_provider.dart';

class AddKeyDialog extends StatefulWidget {
  final ApiKey? existingKey;
  final String? initialKeyValue;

  const AddKeyDialog({super.key, this.existingKey, this.initialKeyValue});

  @override
  State<AddKeyDialog> createState() => _AddKeyDialogState();
}

class _AddKeyDialogState extends State<AddKeyDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _serviceController;
  late final TextEditingController _keyController;
  late final TextEditingController _envController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagsController;
  
  final _formKey = GlobalKey<FormState>();
  bool _obscureKey = true;
  DateTime? _selectedExpires;
  String? _folderId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingKey?.name ?? '');
    _serviceController = TextEditingController(text: widget.existingKey?.service ?? '');
    _keyController = TextEditingController(text: widget.existingKey?.keyValue ?? widget.initialKeyValue ?? '');
    _envController = TextEditingController(text: widget.existingKey?.environment ?? 'prod');
    _notesController = TextEditingController(text: widget.existingKey?.notes ?? '');
    _tagsController = TextEditingController(text: widget.existingKey?.tags.join(', ') ?? '');
    _selectedExpires = widget.existingKey?.expires;
    _folderId = widget.existingKey?.folderId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _serviceController.dispose();
    _keyController.dispose();
    _envController.dispose();
    _notesController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedExpires ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        _selectedExpires = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }

  void _setPreset(int days) {
    setState(() {
      final now = DateTime.now();
      _selectedExpires = DateTime(now.year, now.month, now.day + days, 23, 59, 59);
    });
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final tagsList = _tagsController.text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

      if (widget.existingKey != null) {
        final updated = widget.existingKey!;
        updated.name = _nameController.text.trim();
        updated.service = _serviceController.text.trim();
        updated.keyValue = _keyController.text.trim();
        updated.folderId = _folderId;
        updated.environment = _envController.text.trim();
        updated.notes = _notesController.text.trim();
        updated.tags = tagsList;
        updated.expires = _selectedExpires;
        updated.lastUsed = DateTime.now();

        updated.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'edited'));

        context.read<VaultProvider>().updateKey(updated);
      } else {
        final newKey = ApiKey(
          name: _nameController.text.trim(),
          service: _serviceController.text.trim(),
          keyValue: _keyController.text.trim(),
          folderId: _folderId,
          environment: _envController.text.trim(),
          notes: _notesController.text.trim(),
          tags: tagsList,
          expires: _selectedExpires,
        );
        context.read<VaultProvider>().addKey(newKey);
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingKey != null;
    final provider = context.watch<VaultProvider>();
    final folders = provider.vault?.folders ?? [];

    return AlertDialog(
      title: Text(isEditing ? 'Edit API Key' : 'Add API Key'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Key Name',
                    hintText: 'e.g. OpenAI Personal, Claude Work',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a name' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _serviceController,
                  decoration: const InputDecoration(
                    labelText: 'Service / Provider',
                    hintText: 'e.g. OpenAI, Anthropic, Gemini, Groq, NVIDIA, Grok',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Please enter service name' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _keyController,
                  decoration: InputDecoration(
                    labelText: 'API Key Value',
                    hintText: 'sk-...',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                  obscureText: _obscureKey,
                  validator: (val) => val == null || val.trim().isEmpty ? 'Please enter the API key' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _envController,
                  decoration: const InputDecoration(
                    labelText: 'Environment',
                    hintText: 'prod, staging, dev, test',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Usage',
                    hintText: 'e.g. Used in Cursor, project X',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                if (folders.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: _folderId,
                    decoration: const InputDecoration(
                      labelText: 'Folder',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('No Folder (All Keys)')),
                      ...folders.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))),
                    ],
                    onChanged: (val) => setState(() => _folderId = val),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Tags (comma separated)',
                    hintText: 'e.g. ai, scripts, personal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16161E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.event_outlined, size: 18, color: Colors.tealAccent),
                              SizedBox(width: 8),
                              Text('Key Expiration (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                          if (_selectedExpires != null)
                            InkWell(
                              onTap: () => setState(() => _selectedExpires = null),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Text('Clear', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_selectedExpires != null) ...[
                        Row(
                          children: [
                            Icon(
                              DateTime.now().isAfter(_selectedExpires!) ? Icons.error_outline : Icons.check_circle_outline,
                              size: 16,
                              color: DateTime.now().isAfter(_selectedExpires!) ? Colors.redAccent : Colors.tealAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Expires: ${_selectedExpires!.year}-${_selectedExpires!.month.toString().padLeft(2, '0')}-${_selectedExpires!.day.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: DateTime.now().isAfter(_selectedExpires!) ? Colors.redAccent : Colors.tealAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: const Text('30 Days', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(30),
                          ),
                          ActionChip(
                            label: const Text('60 Days', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(60),
                          ),
                          ActionChip(
                            label: const Text('90 Days', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(90),
                          ),
                          ActionChip(
                            label: const Text('1 Year', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(365),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.calendar_month, size: 14),
                            label: const Text('Custom...', style: TextStyle(fontSize: 11)),
                            onPressed: _pickCustomDate,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(isEditing ? 'Update Key' : 'Save Key'),
        ),
      ],
    );
  }
}
