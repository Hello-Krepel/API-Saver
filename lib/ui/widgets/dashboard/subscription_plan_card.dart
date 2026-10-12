import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/subscription_service.dart';

/// Subscription offer preview. Checkout and entitlement handling are intentionally
/// not connected until the business billing setup is ready.
class SubscriptionPlanCard extends StatelessWidget {
  const SubscriptionPlanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF163B3A),
            const Color(0xFF192532),
            colors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.tealAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.workspace_premium_outlined,
                    color: Colors.tealAccent),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quarterly plan',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(height: 2),
                    Text('One subscription for Android and Windows',
                        style: TextStyle(fontSize: 11, color: Colors.white70)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('SANDBOX',
                    style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.card_giftcard, color: Colors.tealAccent, size: 21),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('30 days free',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      SizedBox(height: 2),
                      Text('Then renews every three months',
                          style:
                              TextStyle(fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 8) / 2;
              return Row(
                children: [
                  _PriceTile(
                    width: tileWidth,
                    region: 'INDIA',
                    price: '₹79',
                    period: '/ 3 months',
                  ),
                  const SizedBox(width: 8),
                  _PriceTile(
                    width: tileWidth,
                    region: 'INTERNATIONAL',
                    price: r'$1',
                    period: '/ 3 months',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.devices_outlined, size: 17, color: Colors.tealAccent),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Unlock your subscription on both Android and Windows.',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _SubscriptionControls(),
        ],
      ),
    );
  }
}

class _SubscriptionControls extends StatelessWidget {
  const _SubscriptionControls();

  @override
  Widget build(BuildContext context) {
    final service = context.watch<SubscriptionService>();
    final localizedPrice = service.product?.price;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        Row(
          children: [
            Icon(
              service.hasActiveSubscription
                  ? Icons.verified_outlined
                  : Icons.info_outline,
              color: service.hasActiveSubscription
                  ? Colors.tealAccent
                  : Colors.white60,
              size: 18,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                service.hasActiveSubscription
                    ? 'SUBSCRIPTION ACTIVE'
                    : 'Subscription status',
                style: TextStyle(
                  color: service.hasActiveSubscription
                      ? Colors.tealAccent
                      : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh subscription status',
              visualDensity: VisualDensity.compact,
              onPressed: service.isBusy ? null : service.refreshEntitlement,
              icon: const Icon(Icons.refresh, size: 18),
            ),
          ],
        ),
        if (service.hasActiveSubscription && service.expiresAt != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Access until ${service.expiresAt!.toLocal().toString().split('.').first}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
        if (service.isAndroid) ...[
          FilledButton.icon(
            onPressed: service.isBusy || !service.canPurchaseOnAndroid
                ? null
                : service.buyAndroidSubscription,
            icon: service.isBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.shop_outlined, size: 18),
            label: Text(localizedPrice == null
                ? 'Google Play plan unavailable'
                : 'Subscribe with Google Play · $localizedPrice'),
          ),
          TextButton.icon(
            onPressed: service.isBusy ? null : service.restoreAndroidPurchases,
            icon: const Icon(Icons.restore, size: 17),
            label: const Text('Restore Google Play purchase'),
          ),
        ] else if (service.isWindows) ...[
          FilledButton.icon(
            onPressed:
                service.isBusy ? null : () => _showWindowsHandoff(context),
            icon: service.isBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.phone_android, size: 18),
            label: const Text('Purchase on paired Android'),
          ),
        ] else ...[
          const Text(
            'Subscribe in the Android app with Google Play, then pair devices to sync status.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
        if (service.message != null) ...[
          const SizedBox(height: 4),
          Text(
            service.message!,
            style: const TextStyle(fontSize: 10, color: Colors.white70),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          service.isAndroid
              ? 'Google Play manages payment and restores purchases for this Google account.'
              : 'Windows entitlement is synced from your paired Android over the local bridge.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 9, color: Colors.white54),
        ),
      ],
    );
  }

  Future<void> _showWindowsHandoff(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Continue on Android'),
        content: const Text(
          'Google Play checkout runs in the Android app. Open D’s API Saver on your paired Android device, choose Settings > Subscription, and tap Subscribe. Then reconnect the bridge here to sync the subscription status.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Got it'))
        ],
      ),
    );
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({
    required this.width,
    required this.region,
    required this.price,
    required this.period,
  });

  final double width;
  final String region;
  final String price;
  final String period;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(region,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w600,
                    color: Colors.white60)),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(price,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.tealAccent)),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(period,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 9, color: Colors.white70)),
                ),
              ],
            ),
          ],
        ),
      );
}
