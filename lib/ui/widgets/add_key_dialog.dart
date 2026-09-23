import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/vault_provider.dart';

class AddKeyDialog extends StatefulWidget {
  final ApiKey? existingKey;
  final String? initialKeyValue;
  final String? initialFolderId;

  const AddKeyDialog({
    super.key,
    this.existingKey,
    this.initialKeyValue,
    this.initialFolderId,
  });

  @override
  State<AddKeyDialog> createState() => _AddKeyDialogState();
}

class _AddKeyDialogState extends State<AddKeyDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _keyController;
  late final TextEditingController _serviceController;
  late final TextEditingController _envController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagsController;

  final _formKey = GlobalKey<FormState>();
  bool _obscureKey = true;
  DateTime? _selectedExpires;
  bool _isNoExpiry = false;
  String? _expiryError;
  String? _folderId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingKey?.name ?? '');
    _keyController = TextEditingController(text: widget.existingKey?.keyValue ?? widget.initialKeyValue ?? '');
    _serviceController = TextEditingController(text: widget.existingKey?.service ?? '');
    _envController = TextEditingController(text: widget.existingKey?.environment ?? 'prod');
    _notesController = TextEditingController(text: widget.existingKey?.notes ?? '');
    _tagsController = TextEditingController(text: widget.existingKey?.tags.join(', ') ?? '');

    if (widget.existingKey != null) {
      if (widget.existingKey!.expires == null) {
        _isNoExpiry = true;
        _selectedExpires = null;
      } else {
        _isNoExpiry = false;
        _selectedExpires = widget.existingKey!.expires;
      }
    } else {
      _selectedExpires = null;
      _isNoExpiry = false;
    }

    _folderId = widget.existingKey?.folderId ?? widget.initialFolderId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keyController.dispose();
    _serviceController.dispose();
    _envController.dispose();
    _notesController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _setNoExpiry() {
    setState(() {
      _isNoExpiry = true;
      _selectedExpires = null;
      _expiryError = null;
    });
  }

  void _pickCustomDate() async {
    final now = DateTime.now();
    final initial = _selectedExpires ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        _isNoExpiry = false;
        _selectedExpires = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        _expiryError = null;
      });
    }
  }

  void _setPreset(int days) {
    setState(() {
      _isNoExpiry = false;
      final now = DateTime.now();
      _selectedExpires = DateTime(now.year, now.month, now.day + days, 23, 59, 59);
      _expiryError = null;
    });
  }

  void _save() async {
    if (_isSaving) return;

    if (!_isNoExpiry && _selectedExpires == null) {
      setState(() {
        _expiryError = 'Please select an expiration date or choose "No Expiry"';
      });
    }

    if (_formKey.currentState!.validate() && (_isNoExpiry || _selectedExpires != null)) {
      setState(() => _isSaving = true);
      try {
        final tagsList = _tagsController.text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
        final vaultProvider = context.read<VaultProvider>();

        if (widget.existingKey != null) {
          final updated = widget.existingKey!;
          updated.name = _nameController.text.trim();
          updated.keyValue = _keyController.text.trim();
          updated.service = _serviceController.text.trim();
          updated.folderId = _folderId;
          updated.environment = _envController.text.trim();
          updated.notes = _notesController.text.trim();
          updated.tags = tagsList;
          updated.expires = _isNoExpiry ? null : _selectedExpires;
          updated.lastUsed = DateTime.now();

          updated.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'edited'));

          await vaultProvider.updateKey(updated);
          if (mounted) {
            Navigator.of(context).pop(updated);
          }
        } else {
          final newKey = ApiKey(
            name: _nameController.text.trim(),
            keyValue: _keyController.text.trim(),
            service: _serviceController.text.trim(),
            folderId: _folderId,
            environment: _envController.text.trim(),
            notes: _notesController.text.trim(),
            tags: tagsList,
            expires: _isNoExpiry ? null : _selectedExpires,
          );
          await vaultProvider.addKey(newKey);
          if (mounted) {
            Navigator.of(context).pop(newKey);
          }
        }
      } catch (e) {
        debugPrint('Failed to save key: $e');
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save key: $e'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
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
                // 1. API Key Name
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

                // 2. API Key Value
                TextFormField(
                  controller: _keyController,
                  decoration: InputDecoration(
                    labelText: 'API Key Value',
                    hintText: 'sk-...',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureKey ? Icons.visibility : Icons.visibility_off,
                        color: _obscureKey ? Colors.grey : Colors.tealAccent,
                      ),
                      tooltip: _obscureKey ? 'Show key' : 'Hide key',
                      onPressed: () => setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                  obscureText: _obscureKey,
                  validator: (val) => val == null || val.trim().isEmpty ? 'Please enter the API key' : null,
                ),
                const SizedBox(height: 14),

                // 3. Service / Provider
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

                // 4. Environment
                TextFormField(
                  controller: _envController,
                  decoration: const InputDecoration(
                    labelText: 'Environment',
                    hintText: 'prod, staging, dev, test',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),

                // 5. Notes / Usage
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

                // 6. Folder Selection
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

                // 7. Tags
                TextFormField(
                  controller: _tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Tags (comma separated)',
                    hintText: 'e.g. ai, scripts, personal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // 8. Key Expiration (Mandatory with "No Expiry")
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16161E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _expiryError != null ? Colors.redAccent : Colors.white12,
                      width: _expiryError != null ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.event_outlined,
                                size: 18,
                                color: _expiryError != null ? Colors.redAccent : Colors.tealAccent,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Key Expiration *',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (_expiryError != null ? Colors.redAccent : Colors.tealAccent).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'REQUIRED',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: _expiryError != null ? Colors.redAccent : Colors.tealAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Status Badge for Expiry Selection
                      if (_isNoExpiry)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.tealAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.all_inclusive, size: 16, color: Colors.tealAccent),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'No Expiry — Key will never expire',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.tealAccent),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_selectedExpires != null)
                        Builder(builder: (context) {
                          final now = DateTime.now();
                          final isToday = _selectedExpires!.year == now.year &&
                              _selectedExpires!.month == now.month &&
                              _selectedExpires!.day == now.day;
                          final isExpired = now.isAfter(_selectedExpires!);

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: (isExpired
                                      ? Colors.redAccent
                                      : (isToday ? Colors.amberAccent : Colors.tealAccent))
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: (isExpired
                                        ? Colors.redAccent
                                        : (isToday ? Colors.amberAccent : Colors.tealAccent))
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isExpired
                                      ? Icons.error_outline
                                      : (isToday ? Icons.timer_outlined : Icons.check_circle_outline),
                                  size: 16,
                                  color: isExpired
                                      ? Colors.redAccent
                                      : (isToday ? Colors.amberAccent : Colors.tealAccent),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isToday
                                        ? 'Expires Today (End of Day)'
                                        : 'Expires: ${_selectedExpires!.year}-${_selectedExpires!.month.toString().padLeft(2, '0')}-${_selectedExpires!.day.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isExpired
                                          ? Colors.redAccent
                                          : (isToday ? Colors.amberAccent : Colors.tealAccent),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        })
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, size: 16, color: Colors.grey),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Select "No Expiry" or choose a duration below',
                                  style: TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (_expiryError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _expiryError!,
                          style: const TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.w500),
                        ),
                      ],

                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            avatar: const Icon(Icons.all_inclusive, size: 14),
                            label: const Text('No Expiry', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            selected: _isNoExpiry,
                            selectedColor: Colors.tealAccent.withValues(alpha: 0.25),
                            onSelected: (_) => _setNoExpiry(),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.today, size: 13, color: Colors.amberAccent),
                            label: const Text('Today', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(0),
                          ),
                          ActionChip(
                            label: const Text('Tomorrow', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(1),
                          ),
                          ActionChip(
                            label: const Text('7 Days', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(7),
                          ),
                          ActionChip(
                            label: const Text('30 Days', style: TextStyle(fontSize: 11)),
                            onPressed: () => _setPreset(30),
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
                            label: const Text('Custom Date...', style: TextStyle(fontSize: 11)),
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
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(isEditing ? 'Update Key' : 'Save Key'),
        ),
      ],
    );
  }
}
