import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/price_formatter.dart';
import '../../domain/entities/order.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (r == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text('No order to show.', textAlign: TextAlign.center),
            )
          else ...[
            Icon(Icons.check_circle, size: 64, color: Colors.green.shade700),
            const SizedBox(height: 8),
            Text(
              '${r.order.side.label} order executed',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            InfoRow(label: 'Stock', value: r.order.symbol),
            InfoRow(label: 'Side', value: r.order.side.label),
            InfoRow(label: 'Quantity', value: '${r.order.quantity}'),
            InfoRow(
              label: 'Price',
              value: PriceFormatter.price(r.order.price),
              style: tabular,
            ),
            InfoRow(
              label: 'Order value',
              value: PriceFormatter.price(r.order.value),
              style: tabular.copyWith(fontWeight: FontWeight.w600),
            ),
            const Divider(height: 32),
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
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => _done(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
