import 'package:flutter/material.dart';

class ExpirationBanner extends StatelessWidget {
  final int expiredCount;
  final int expiringSoonCount;
  final bool filterExpiringOnly;
  final VoidCallback onToggleFilter;
  final VoidCallback onDismiss;

  const ExpirationBanner({
    super.key,
    required this.expiredCount,
    required this.expiringSoonCount,
    required this.filterExpiringOnly,
    required this.onToggleFilter,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (expiredCount == 0 && expiringSoonCount == 0) {
      return const SizedBox.shrink();
    }

    final hasExpired = expiredCount > 0;
    final primaryColor = hasExpired ? Colors.redAccent : Colors.amberAccent;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            hasExpired ? Icons.error_outline : Icons.warning_amber_rounded,
            color: primaryColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              [
                if (expiredCount > 0)
                  '$expiredCount key${expiredCount == 1 ? "" : "s"} expired',
                if (expiringSoonCount > 0)
                  '$expiringSoonCount expiring soon',
              ].join(', '),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: onToggleFilter,
            child: Text(
              filterExpiringOnly ? 'Show All' : 'Filter',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: Colors.grey),
            tooltip: 'Dismiss',
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
