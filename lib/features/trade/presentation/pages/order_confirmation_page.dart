import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../../core/widgets/fade_in.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_side.dart';
import '../widgets/info_row.dart';

/// Shown after an order executes. [receipt] is null if opened without one
/// (e.g. a reloaded web URL).
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.receipt});

  final OrderReceipt? receipt;

  void _done(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = receipt;
    const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

    final buy = r?.order.side == OrderSide.buy;
    final accent = r == null
        ? AppColors.teal
        : buy
        ? AppColors.gain
        : AppColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (r == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text('No order to show.', textAlign: TextAlign.center),
            )
          else ...[
            Center(child: _SuccessBadge(color: accent)),
            const SizedBox(height: 16),
            FadeIn(
              delay: const Duration(milliseconds: 120),
              child: Text(
                '${r.order.side.label} order executed',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Filled at market price',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 24),
            FadeIn(
              delay: const Duration(milliseconds: 200),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      InfoRow(label: 'Stock', value: r.order.symbol),
                      InfoRow(
                        label: 'Side',
                        value: r.order.side.label,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      InfoRow(label: 'Quantity', value: '${r.order.quantity}'),
                      InfoRow(
                        label: 'Price',
                        value: PriceFormatter.price(r.order.price),
                        style: tabular,
                      ),
                      InfoRow(
                        label: 'Order value',
                        value: PriceFormatter.price(r.order.value),
                        style: tabular.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Divider(height: 24),
                      InfoRow(
                        label: 'Wallet balance',
                        value: PriceFormatter.price(r.balanceAfter),
                        style: tabular,
                      ),
                      InfoRow(
                        label: 'Holding',
                        value: r.holdingQuantityAfter == 0
                            ? 'None'
                            : '${r.holdingQuantityAfter} @ '
                                  '${PriceFormatter.price(r.avgCostAfter!)} avg',
                        style: tabular,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            onPressed: () => _done(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

/// Check mark that pops in once (elastic scale) inside a soft glow.
class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.14),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 28),
          ],
        ),
        child: Icon(Icons.check_rounded, size: 52, color: color),
      ),
    );
  }
}
