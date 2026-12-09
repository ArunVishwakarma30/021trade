import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/price_formatter.dart';
import '../../../market_data/domain/entities/stock.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';

/// One watchlist row with a live quote. Rebuilds only when its own stock changes.
class StockRow extends StatelessWidget {
  const StockRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.onTap,
  });

  final String symbol;

  /// Position in the reorderable list, used by the drag handle.
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketCubit, MarketState, Stock?>(
      selector: (state) => state[symbol],
      builder: (context, stock) {
        final theme = Theme.of(context);
        final change = stock?.dayChange ?? 0;
        final color = change > 0
            ? Colors.green.shade700
            : change < 0
            ? Colors.red.shade700
            : theme.colorScheme.onSurfaceVariant;

        return ListTile(
          onTap: onTap,
          leading: ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_handle),
          ),
          title: Text(
            symbol,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: stock == null
              ? const Text('—')
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      PriceFormatter.price(stock.price),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '${PriceFormatter.change(change)} '
                      '(${PriceFormatter.percent(stock.dayChangePercent)})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
