import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../../trade/domain/repositories/portfolio_unit_of_work.dart';
import '../cubit/portfolio_cubit.dart';
import '../cubit/portfolio_state.dart';
import '../widgets/holding_row.dart';
import '../widgets/portfolio_summary_card.dart';

/// Holdings with live value and P&L.
///
/// Needs a [MarketCubit] and a [PortfolioUnitOfWork] above it in the tree.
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

class _PortfolioViewState extends State<_PortfolioView> {
  late final GoRouter _router = GoRouter.of(context);
  bool _isTop = true;

  @override
  void initState() {
    super.initState();
    _router.routerDelegate.addListener(_onRouteChanged);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  /// Reloads holdings whenever this page becomes the top route again, e.g.
  /// after an order (the ticket is replaced by the confirmation, so awaiting
  /// the push would never complete).
  void _onRouteChanged() {
    // `state` is the top-most route, including imperatively pushed ones.
    final isTop = _router.state.matchedLocation == AppRoutes.portfolio;
    if (isTop && !_isTop) context.read<PortfolioCubit>().load();
    _isTop = isTop;
  }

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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Icon(Icons.sort),
                    const SizedBox(width: 4),
                    Text(sort.label),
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
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No holdings yet.\nBuy a stock to see it here.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: state.order.length + 1,
            separatorBuilder: (_, i) =>
                i == 0 ? const SizedBox.shrink() : const Divider(height: 1),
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
