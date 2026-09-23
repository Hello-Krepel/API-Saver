import 'package:flutter/material.dart';
import '../../../models/api_key.dart';
import '../../screens/key_detail_screen.dart';

class KeyCard extends StatelessWidget {
  final ApiKey apiKey;
  final bool isRevealed;
  final VoidCallback onToggleReveal;
  final VoidCallback onToggleFavorite;
  final VoidCallback onCopy;

  const KeyCard({
    super.key,
    required this.apiKey,
    required this.isRevealed,
    required this.onToggleReveal,
    required this.onToggleFavorite,
    required this.onCopy,
  });

  static String maskKey(String key) {
    if (key.length <= 8) {
      return '••••••••';
    }
    final prefix = key.substring(0, 3);
    final suffix = key.substring(key.length - 4);
    return '$prefix••••••••••••$suffix';
  }

  static Color getEnvColor(String env) {
    switch (env.toLowerCase()) {
      case 'prod':
      case 'production':
        return Colors.orangeAccent;
      case 'staging':
        return Colors.purpleAccent;
      case 'dev':
      case 'development':
        return Colors.blueAccent;
      case 'test':
        return Colors.tealAccent;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final envColor = getEnvColor(apiKey.environment);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white10),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => KeyDetailScreen(keyId: apiKey.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      apiKey.service.isNotEmpty ? apiKey.service[0].toUpperCase() : '?',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          apiKey.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          apiKey.service,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: envColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: envColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      apiKey.environment.toUpperCase(),
                      style: TextStyle(
                        color: envColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (apiKey.isExpired) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 11, color: Colors.redAccent),
                          SizedBox(width: 3),
                          Text(
                            'EXPIRED',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (apiKey.isExpiringSoon) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.amberAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timer_outlined, size: 11, color: Colors.amberAccent),
                          const SizedBox(width: 3),
                          Text(
                            apiKey.daysUntilExpiration == 0
                                ? 'EXP TODAY'
                                : 'EXP: ${apiKey.daysUntilExpiration}D',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF16161E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isRevealed ? apiKey.keyValue : maskKey(apiKey.keyValue),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: isRevealed ? Colors.greenAccent : Colors.grey.shade300,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isRevealed ? Icons.visibility_off : Icons.visibility,
                        size: 18,
                        color: isRevealed ? Colors.tealAccent : Colors.grey,
                      ),
                      tooltip: isRevealed ? 'Hide' : 'Reveal',
                      onPressed: onToggleReveal,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(
                        apiKey.isFavorite ? Icons.star : Icons.star_border,
                        size: 18,
                        color: apiKey.isFavorite ? Colors.amber : Colors.grey,
                      ),
                      tooltip: apiKey.isFavorite
                          ? 'Remove from Widget/Favorites'
                          : 'Add to Widget/Favorites',
                      onPressed: onToggleFavorite,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18, color: Colors.tealAccent),
                      tooltip: 'Copy API Key',
                      onPressed: onCopy,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                    ),
                  ],
                ),
              ),
              if (apiKey.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  apiKey.notes,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
