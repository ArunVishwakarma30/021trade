import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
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
      builder: (context, summary) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F3B39), Color(0xFF1E1B4B)],
          ),
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.25)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 18,
                  color: AppColors.teal,
                ),
                const SizedBox(width: 8),
                Text(
                  'Total P&L',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PnlText(
                  key: const Key('totalPnl'),
                  pnl: summary.pnl,
                  percent: summary.pnlPercent,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
            const SizedBox(height: 16),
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
          ],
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
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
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
