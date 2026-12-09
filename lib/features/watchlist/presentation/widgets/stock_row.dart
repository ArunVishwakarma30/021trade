import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../../core/widgets/change_badge.dart';
import '../../../../core/widgets/stock_avatar.dart';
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

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 72,
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(10, 16, 6, 16),
                      child: Icon(Icons.drag_handle, size: 20),
                    ),
                  ),
                  StockAvatar(symbol: symbol),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'NSE',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: stock == null
                        ? const Text('—')
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                PriceFormatter.price(stock.price),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              ChangeBadge(
                                direction: change,
                                text:
                                    '${PriceFormatter.change(change)} '
                                    '(${PriceFormatter.percent(stock.dayChangePercent)})',
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
