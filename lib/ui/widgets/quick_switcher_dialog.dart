import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/api_key.dart';
import '../../models/usage_log.dart';
import '../../providers/vault_provider.dart';
import '../../core/clipboard_service.dart';

class QuickSwitcherDialog extends StatefulWidget {
  final VoidCallback? onDismissed;
  const QuickSwitcherDialog({super.key, this.onDismissed});

  @override
  State<QuickSwitcherDialog> createState() => _QuickSwitcherDialogState();
}

class _QuickSwitcherDialogState extends State<QuickSwitcherDialog> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  List<ApiKey> _allKeys = [];
  List<ApiKey> _filteredKeys = [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<VaultProvider>();
      if (!provider.isUnlocked) {
        // Close if the vault is locked. Let the user unlock it normally via the main screen.
        widget.onDismissed?.call();
        Navigator.pop(context);
        return;
      }
      
      setState(() {
        _allKeys = provider.vault?.keys ?? [];
        _filteredKeys = List.from(_allKeys);
      });
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    widget.onDismissed?.call();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    query = query.toLowerCase();
    setState(() {
      _filteredKeys = _allKeys.where((k) {
        return k.name.toLowerCase().contains(query) ||
            k.service.toLowerCase().contains(query) ||
            k.environment.toLowerCase().contains(query);
      }).toList();
      _selectedIndex = 0;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        setState(() {
          if (_selectedIndex < _filteredKeys.length - 1) {
            _selectedIndex++;
          }
        });
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        setState(() {
          if (_selectedIndex > 0) {
            _selectedIndex--;
          }
        });
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.enter) {
        _selectCurrentKey();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onDismissed?.call();
        Navigator.pop(context);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _selectCurrentKey() async {
    if (_filteredKeys.isEmpty) return;
    final selectedKey = _filteredKeys[_selectedIndex];
    
    // Copy to clipboard
    ClipboardService.copyToClipboard(selectedKey.keyValue);
    
    // Add usage log
    final provider = context.read<VaultProvider>();
    selectedKey.addUsageLog(UsageLog(action: 'copied', timestamp: DateTime.now()));
    await provider.updateKey(selectedKey);

    widget.onDismissed?.call();
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied "${selectedKey.name}" to clipboard'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.teal.shade800,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        widget.onDismissed?.call();
        Navigator.pop(context);
      },
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              // Prevent taps inside the dialog card from dismissing it
            },
            child: Container(
              width: 600,
              constraints: const BoxConstraints(maxHeight: 400),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E28).withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24, width: 1),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Colors.tealAccent, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Focus(
                        onKeyEvent: _handleKeyEvent,
                        child: TextField(
                          controller: _searchController,
                          focusNode: _focusNode,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(fontSize: 20, color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Search API Keys...',
                            hintStyle: TextStyle(color: Colors.white30),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_filteredKeys.isNotEmpty) const Divider(height: 1, color: Colors.white12),
              if (_filteredKeys.isNotEmpty)
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredKeys.length,
                    itemBuilder: (context, index) {
                      final key = _filteredKeys[index];
                      final isSelected = index == _selectedIndex;
                      
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedIndex = index);
                          _selectCurrentKey();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.tealAccent.withValues(alpha: 0.1) : Colors.transparent,
                            border: Border(
                              left: BorderSide(
                                color: isSelected ? Colors.tealAccent : Colors.transparent,
                                width: 4,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    key.service.isNotEmpty ? key.service[0].toUpperCase() : '?',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.tealAccent),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      key.name,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected ? Colors.white : Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${key.service} • ${key.environment}',
                                      style: TextStyle(fontSize: 12, color: Colors.white54),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Text(
                                  '↵ to copy',
                                  style: TextStyle(color: Colors.tealAccent, fontSize: 12),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (_filteredKeys.isEmpty && _searchController.text.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No keys found.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}
