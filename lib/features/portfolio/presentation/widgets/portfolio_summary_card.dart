import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/price_formatter.dart';
import '../../domain/entities/portfolio_position.dart';
import '../cubit/portfolio_cubit.dart';
import '../cubit/portfolio_state.dart';
import 'pnl_text.dart';

/// Total invested, current value and P&L. Rebuilds only when totals change.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocSelector<PortfolioCubit, PortfolioState, PortfolioSummary>(
      selector: (s) => s.summary,
      builder: (context, summary) => Card(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Figure(
                      key: const Key('totalInvested'),
                      label: 'Invested',
                      value: PriceFormatter.price(summary.invested),
                    ),
                  ),
                  Expanded(
                    child: _Figure(
                      key: const Key('totalValue'),
                      label: 'Current value',
                      value: PriceFormatter.price(summary.currentValue),
                      end: true,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Text('Total P&L', style: theme.textTheme.labelLarge),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PnlText(
                          key: const Key('totalPnl'),
                          pnl: summary.pnl,
                          percent: summary.pnlPercent,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    super.key,
    required this.label,
    required this.value,
    this.end = false,
  });

  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
