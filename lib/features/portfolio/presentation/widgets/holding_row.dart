import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/price_formatter.dart';
import '../../../../core/widgets/stock_avatar.dart';
import '../../domain/entities/portfolio_position.dart';
import '../cubit/portfolio_cubit.dart';
import '../cubit/portfolio_state.dart';
import 'pnl_text.dart';

/// One holding. Rebuilds only when its own position (holding or LTP) changes.
class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const tabular = [FontFeature.tabularFigures()];
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: tabular,
    );

    return BlocSelector<PortfolioCubit, PortfolioState, PortfolioPosition?>(
      selector: (s) => s.position(symbol),
      builder: (context, p) {
        if (p == null) return const SizedBox.shrink();
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
              child: Row(
                children: [
                  StockAvatar(symbol: symbol),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Qty ${p.quantity} · Avg ${PriceFormatter.price(p.avgCost)}',
                            style: muted,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'LTP ${p.ltp == null ? '—' : PriceFormatter.price(p.ltp!)}',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            PriceFormatter.price(p.currentValue),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: tabular,
                            ),
                          ),
                          const SizedBox(height: 4),
                          PnlText(
                            pnl: p.pnl,
                            percent: p.pnlPercent,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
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
