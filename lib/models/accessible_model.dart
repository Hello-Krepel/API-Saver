class AccessibleModel {
  final String id;
  final String name;
  final String? description;
  final int? contextWindow;
  final String? ownedBy;
  final List<String> capabilities;

  const AccessibleModel({
    required this.id,
    required this.name,
    this.description,
    this.contextWindow,
    this.ownedBy,
    this.capabilities = const [],
  });

  factory AccessibleModel.fromOpenAI(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    return AccessibleModel(
      id: id,
      name: id,
      ownedBy: json['owned_by'] as String?,
    );
  }

  factory AccessibleModel.fromGemini(Map<String, dynamic> json) {
    final rawName = json['name'] as String? ?? '';
    // Format is typically "models/gemini-1.5-flash"
    final cleanId = rawName.startsWith('models/') ? rawName.substring(7) : rawName;
    final displayName = json['displayName'] as String? ?? cleanId;
    final methods = (json['supportedGenerationMethods'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return AccessibleModel(
      id: cleanId,
      name: displayName,
      description: json['description'] as String?,
      contextWindow: json['inputTokenLimit'] as int?,
      ownedBy: 'Google',
      capabilities: methods,
    );
  }

  factory AccessibleModel.fromAnthropic(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    final displayName = json['display_name'] as String? ?? id;

    return AccessibleModel(
      id: id,
      name: displayName,
      ownedBy: 'Anthropic',
    );
  }

  factory AccessibleModel.fromGroq(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    return AccessibleModel(
      id: id,
      name: id,
      contextWindow: json['context_window'] as int?,
      ownedBy: json['owned_by'] as String? ?? 'Groq',
    );
  }

  factory AccessibleModel.fromMistral(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    final name = json['name'] as String? ?? id;
    return AccessibleModel(
      id: id,
      name: name,
      description: json['description'] as String?,
      contextWindow: json['max_context_length'] as int?,
      ownedBy: 'Mistral AI',
    );
  }

  factory AccessibleModel.fromCohere(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? 'unknown';
    final endpoints = (json['endpoints'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return AccessibleModel(
      id: name,
      name: name,
      contextWindow: json['context_length'] as int?,
      ownedBy: 'Cohere',
      capabilities: endpoints,
    );
  }

  factory AccessibleModel.fromOpenRouter(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    final name = json['name'] as String? ?? id;
    final contextLength = json['context_length'] as int?;

    return AccessibleModel(
      id: id,
      name: name,
      description: json['description'] as String?,
      contextWindow: contextLength,
      ownedBy: id.contains('/') ? id.split('/').first : 'OpenRouter',
    );
  }

  factory AccessibleModel.fromNvidia(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    return AccessibleModel(
      id: id,
      name: id,
      ownedBy: json['owned_by'] as String? ?? (id.contains('/') ? id.split('/').first : 'NVIDIA'),
    );
  }

  factory AccessibleModel.fromGrok(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'unknown';
    return AccessibleModel(
      id: id,
      name: id,
      ownedBy: json['owned_by'] as String? ?? 'xAI',
    );
  }
}

class ModelDiscoveryResult {
  final bool isSuccess;
  final String providerName;
  final List<AccessibleModel> models;
  final String? errorMessage;

  const ModelDiscoveryResult({
    required this.isSuccess,
    required this.providerName,
    this.models = const [],
    this.errorMessage,
  });

  factory ModelDiscoveryResult.success({
    required String providerName,
    required List<AccessibleModel> models,
  }) {
    return ModelDiscoveryResult(
      isSuccess: true,
      providerName: providerName,
      models: models,
    );
  }

  factory ModelDiscoveryResult.failure({
    required String providerName,
    required String errorMessage,
  }) {
    return ModelDiscoveryResult(
      isSuccess: false,
      providerName: providerName,
      errorMessage: errorMessage,
    );
  }
}
