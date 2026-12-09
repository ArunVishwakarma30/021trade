import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../../trade/domain/repositories/portfolio_unit_of_work.dart';
import '../cubit/portfolio_cubit.dart';
import '../cubit/portfolio_state.dart';
import '../widgets/holding_row.dart';
import '../widgets/portfolio_summary_card.dart';

/// Holdings with live value and P&L.
///
/// Needs a [MarketCubit], a [PortfolioUnitOfWork] and an [AppRouteObserver]
/// above it in the tree.
class PortfolioPage extends StatelessWidget {
  const PortfolioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PortfolioCubit(
        holdings: context.read<PortfolioUnitOfWork>().holdings,
        market: context.read<MarketCubit>(),
      )..load(),
      child: const _PortfolioView(),
    );
  }
}

class _PortfolioView extends StatefulWidget {
  const _PortfolioView();

  @override
  State<_PortfolioView> createState() => _PortfolioViewState();
}

class _PortfolioViewState extends State<_PortfolioView> with RouteAware {
  AppRouteObserver? _routeObserver;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_routeObserver == null && route != null) {
      _routeObserver = context.read<AppRouteObserver>()..subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// A page above this one was popped (e.g. "Done" on the order
  /// confirmation): holdings may have changed, so reload them.
  @override
  void didPopNext() => context.read<PortfolioCubit>().load();

  void _openTrade(String symbol) => context.push(AppRoutes.trade(symbol));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        actions: [
          BlocSelector<PortfolioCubit, PortfolioState, PortfolioSort>(
            selector: (s) => s.sort,
            builder: (context, sort) => PopupMenuButton<PortfolioSort>(
              tooltip: 'Sort',
              initialValue: sort,
              onSelected: context.read<PortfolioCubit>().setSort,
              itemBuilder: (_) => [
                for (final s in PortfolioSort.values)
                  CheckedPopupMenuItem(
                    value: s,
                    checked: s == sort,
                    child: Text('Sort by ${s.label}'),
                  ),
              ],
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.swap_vert_rounded,
                      size: 18,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      sort.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        // Rebuild the list only when loading finishes or the order changes;
        // rows and the summary update themselves on each tick.
        buildWhen: (a, b) =>
            a.isLoading != b.isLoading || !listEquals(a.order, b.order),
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.order.isEmpty) {
            return const EmptyState(
              icon: Icons.pie_chart_outline_rounded,
              message: 'No holdings yet.\nBuy a stock to see it here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: state.order.length + 1,
            separatorBuilder: (_, i) =>
                i == 0 ? const _SectionLabel() : const SizedBox(height: 10),
            itemBuilder: (context, i) {
              if (i == 0) return const PortfolioSummaryCard();
              final symbol = state.order[i - 1];
              return HoldingRow(
                key: ValueKey(symbol),
                symbol: symbol,
                onTap: () => _openTrade(symbol),
              );
            },
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Text(
        'HOLDINGS',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textMuted,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}
