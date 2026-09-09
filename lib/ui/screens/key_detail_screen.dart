import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/clipboard_service.dart';
import '../../providers/settings_provider.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/vault_provider.dart';
import '../../core/key_tester_service.dart';
import '../widgets/add_key_dialog.dart';

class KeyDetailScreen extends StatefulWidget {
  final String keyId;

  const KeyDetailScreen({super.key, required this.keyId});

  @override
  State<KeyDetailScreen> createState() => _KeyDetailScreenState();
}

class _KeyDetailScreenState extends State<KeyDetailScreen> {
  bool _isRevealed = false;
  bool _isTesting = false;

  void _testKey(ApiKey key) async {
    final vaultProvider = context.read<VaultProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    setState(() => _isTesting = true);
    final result = await KeyTesterService.testKey(key);
    if (!mounted) return;
    setState(() => _isTesting = false);

    key.lastTestedStatus = result;
    key.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'tested', details: 'Result: $result'));
    await vaultProvider.updateKey(key);

    Color resultColor;
    if (result == 'valid') {
      resultColor = Colors.greenAccent;
    } else if (result == 'invalid') {
      resultColor = Colors.redAccent;
    } else {
      resultColor = Colors.orangeAccent;
    }

    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('Test Result: ${result.toUpperCase()}'),
        backgroundColor: resultColor.withValues(alpha: 0.2),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _copyToClipboard(ApiKey key) async {
    final settings = context.read<SettingsProvider>();
    final vaultProvider = context.read<VaultProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    ClipboardService.copyToClipboard(key.keyValue, clearAfter30s: settings.clearClipboardAfter30s);
    
    key.addUsageLog(UsageLog(timestamp: DateTime.now(), action: 'copied'));
    await vaultProvider.updateKey(key);

    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      const SnackBar(
        content: Text('API Key copied to clipboard!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ApiKey key) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete API Key'),
        content: Text('Are you sure you want to delete "${key.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              context.read<VaultProvider>().deleteKey(key.id);
              Navigator.of(ctx).pop(); // close dialog
              Navigator.of(context).pop(); // return to dashboard
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _editKey(BuildContext context, ApiKey key) {
    showDialog(
      context: context,
      builder: (ctx) => AddKeyDialog(existingKey: key),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VaultProvider>();
    final keys = provider.vault?.keys ?? [];
    final keyIndex = keys.indexWhere((k) => k.id == widget.keyId);

    if (keyIndex == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Key Details')),
        body: const Center(child: Text('Key not found or was deleted.')),
      );
    }

    final key = keys[keyIndex];

    Color envColor = Colors.tealAccent;
    if (key.environment.toLowerCase() == 'prod' || key.environment.toLowerCase() == 'production') {
      envColor = Colors.orangeAccent;
    } else if (key.environment.toLowerCase() == 'test') {
      envColor = Colors.blueAccent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(key.name),
        actions: [
          IconButton(
            icon: Icon(
              key.isFavorite ? Icons.star : Icons.star_border,
              color: key.isFavorite ? Colors.amber : null,
            ),
            tooltip: key.isFavorite ? 'Remove from Widget/Favorites' : 'Add to Widget/Favorites',
            onPressed: () => provider.toggleFavorite(key.id),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Key',
            onPressed: () => _editKey(context, key),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Delete Key',
            onPressed: () => _confirmDelete(context, key),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Expiry Warning Banner
            if (key.isExpired) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'API Key Expired',
                            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'This key expired (${key.expirationLabel}). Rotate this key in ${key.service} and update it here.',
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () => _editKey(context, key),
                      child: const Text('Update', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ] else if (key.isExpiringSoon) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: Colors.amberAccent, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Expiring Soon',
                            style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'This key ${key.expirationLabel}. Generate and replace it soon to avoid downtime.',
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade800,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () => _editKey(context, key),
                      child: const Text('Renew', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ],

            // Service & Environment Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text(
                        key.service.isNotEmpty ? key.service[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            key.name,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            key.service,
                            style: TextStyle(fontSize: 15, color: Colors.grey.shade400),
                          ),
                          if (key.lastTestedStatus != 'untested') ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  key.lastTestedStatus == 'valid'
                                      ? Icons.check_circle
                                      : key.lastTestedStatus == 'invalid'
                                          ? Icons.cancel
                                          : Icons.help_outline,
                                  size: 14,
                                  color: key.lastTestedStatus == 'valid'
                                      ? Colors.greenAccent
                                      : key.lastTestedStatus == 'invalid'
                                          ? Colors.redAccent
                                          : Colors.orangeAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Tested: ${key.lastTestedStatus.toUpperCase()}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: key.lastTestedStatus == 'valid'
                                        ? Colors.greenAccent
                                        : key.lastTestedStatus == 'invalid'
                                            ? Colors.redAccent
                                            : Colors.orangeAccent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: envColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: envColor.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        key.environment.toUpperCase(),
                        style: TextStyle(
                          color: envColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Stored API Key Section
            const Text(
              'SECRET API KEY',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E28),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    _isRevealed
                        ? key.keyValue
                        : ('•' * (key.keyValue.length > 28 ? 28 : key.keyValue.length)),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      letterSpacing: _isRevealed ? 0.5 : 2.0,
                      color: _isRevealed ? Colors.greenAccent : Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: Icon(_isRevealed ? Icons.visibility_off : Icons.visibility),
                        label: Text(_isRevealed ? 'Hide' : 'Reveal Key'),
                        onPressed: () => setState(() => _isRevealed = !_isRevealed),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: _isTesting 
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) 
                            : const Icon(Icons.science_outlined, size: 18),
                        label: const Text('Test Key'),
                        onPressed: _isTesting ? null : () => _testKey(key),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                        ),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy Key'),
                        onPressed: () => _copyToClipboard(key),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Notes Section
            if (key.notes.isNotEmpty) ...[
              const Text(
                'NOTES & USAGE',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E28),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Text(
                  key.notes,
                  style: const TextStyle(fontSize: 14, color: Colors.white),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Metadata info
            const Text(
              'METADATA',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildMetaRow('Created At', _formatDate(key.created)),
                    const Divider(height: 20),
                    _buildMetaRow('Last Modified', _formatDate(key.lastUsed)),
                    if (key.expires != null) ...[
                      const Divider(height: 20),
                      _buildMetaRow(
                        'Expires On',
                        '${_formatDate(key.expires!)} (${key.expirationLabel})',
                        valueColor: key.isExpired
                            ? Colors.redAccent
                            : (key.isExpiringSoon ? Colors.amberAccent : null),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Usage Logs Section
            if (key.usageHistory.isNotEmpty) ...[
              const Text(
                'USAGE LOGS',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: key.usageHistory.take(10).map((log) {
                      IconData actionIcon;
                      Color actionColor;

                      switch (log.action) {
                        case 'copied':
                          actionIcon = Icons.content_copy;
                          actionColor = Colors.tealAccent;
                          break;
                        case 'tested':
                          actionIcon = Icons.science_outlined;
                          actionColor = Colors.blueAccent;
                          break;
                        case 'edited':
                          actionIcon = Icons.edit_outlined;
                          actionColor = Colors.orangeAccent;
                          break;
                        default:
                          actionIcon = Icons.history;
                          actionColor = Colors.grey;
                      }

                      return ListTile(
                        dense: true,
                        leading: Icon(actionIcon, color: actionColor, size: 20),
                        title: Text(log.action.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: log.details != null ? Text(log.details!, style: const TextStyle(fontSize: 12)) : null,
                        trailing: Text(
                          _formatDate(log.timestamp),
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: valueColor ?? Colors.white,
          ),
        ),
      ],
    );
  }
}
