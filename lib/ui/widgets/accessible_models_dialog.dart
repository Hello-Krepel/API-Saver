import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/api_key.dart';
import '../../models/accessible_model.dart';
import '../../core/model_discovery_service.dart';

class AccessibleModelsDialog extends StatefulWidget {
  final ApiKey apiKey;

  const AccessibleModelsDialog({super.key, required this.apiKey});

  static Future<void> show(BuildContext context, {required ApiKey apiKey}) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => AccessibleModelsDialog(apiKey: apiKey),
    );
  }

  @override
  State<AccessibleModelsDialog> createState() => _AccessibleModelsDialogState();
}

class _AccessibleModelsDialogState extends State<AccessibleModelsDialog> {
  final ModelDiscoveryService _service = ModelDiscoveryService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  ModelDiscoveryResult? _result;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadModels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadModels() async {
    setState(() {
      _isLoading = true;
    });

    final result = await _service.fetchAccessibleModels(widget.apiKey);

    if (mounted) {
      setState(() {
        _isLoading = false;
        _result = result;
      });
    }
  }

  void _copyModelId(String modelId) {
    Clipboard.setData(ClipboardData(text: modelId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check, color: Colors.tealAccent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Copied "$modelId" to clipboard',
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatContextWindow(int tokens) {
    if (tokens >= 1000000) {
      return '${(tokens / 1000000).toStringAsFixed(tokens % 1000000 == 0 ? 0 : 1)}M';
    } else if (tokens >= 1000) {
      return '${(tokens / 1000).toStringAsFixed(tokens % 1000 == 0 ? 0 : 1)}K';
    }
    return tokens.toString();
  }

  @override
  Widget build(BuildContext context) {
    final allModels = _result?.models ?? [];
    final filteredModels = allModels.where((m) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return m.id.toLowerCase().contains(q) ||
          m.name.toLowerCase().contains(q) ||
          (m.description?.toLowerCase().contains(q) ?? false) ||
          (m.ownedBy?.toLowerCase().contains(q) ?? false);
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: const Color(0xFF181824),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 650),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepPurpleAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_awesome, color: Colors.tealAccent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_result?.providerName ?? widget.apiKey.service} Models',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Key: ${widget.apiKey.name} • ${_isLoading ? 'Querying...' : '${allModels.length} models'}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh, size: 20),
                    tooltip: 'Refresh Models',
                    onPressed: _isLoading ? null : _loadModels,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Filter Box
              if (!_isLoading && _result != null && _result!.isSuccess && allModels.isNotEmpty) ...[
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search models by ID, name, or capability (e.g. gpt-4, vision, flash)...',
                    hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                    prefixIcon: const Icon(Icons.search, size: 20, color: Colors.grey),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF222232),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),
                const SizedBox(height: 12),
              ],

              // Content Area
              Expanded(
                child: _buildBody(allModels, filteredModels),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(List<AccessibleModel> allModels, List<AccessibleModel> filteredModels) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Connecting to API provider...', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 4),
            Text('Fetching authorized model catalog', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    if (_result == null || !_result!.isSuccess) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 44),
              const SizedBox(height: 12),
              const Text('Could Not Fetch Models', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                _result?.errorMessage ?? 'An unknown error occurred while retrieving models.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Try Again'),
                onPressed: _loadModels,
              ),
            ],
          ),
        ),
      );
    }

    if (allModels.isEmpty) {
      return const Center(
        child: Text('No models were returned by this provider.', style: TextStyle(color: Colors.white70)),
      );
    }

    if (filteredModels.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 36, color: Colors.grey),
            const SizedBox(height: 8),
            Text('No models match "$_searchQuery"', style: const TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: filteredModels.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final model = filteredModels[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF222232),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      model.id,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.tealAccent,
                      ),
                    ),
                    if (model.name.isNotEmpty && model.name != model.id) ...[
                      const SizedBox(height: 2),
                      Text(
                        model.name,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (model.description != null && model.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        model.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: Colors.white70),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (model.ownedBy != null)
                          _buildBadge(model.ownedBy!, Colors.deepPurpleAccent),
                        if (model.contextWindow != null)
                          _buildBadge('${_formatContextWindow(model.contextWindow!)} tokens', Colors.blueAccent),
                        ...model.capabilities.take(3).map((cap) => _buildBadge(cap, Colors.tealAccent)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.copy, size: 16, color: Colors.white70),
                tooltip: 'Copy "${model.id}"',
                onPressed: () => _copyModelId(model.id),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}
