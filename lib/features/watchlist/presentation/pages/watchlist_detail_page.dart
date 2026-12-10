import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../domain/entities/watchlist.dart';
import '../cubit/watchlists_cubit.dart';
import '../cubit/watchlists_state.dart';
import '../widgets/stock_picker_dialog.dart';
import '../widgets/stock_row.dart';

/// One watchlist: live stock rows that can be reordered (drag handle),
/// removed (swipe, with Undo) and tapped to open the trade ticket.
class WatchlistDetailPage extends StatelessWidget {
  const WatchlistDetailPage({super.key, required this.watchlistId});

  final int watchlistId;

  Future<void> _addStock(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistsCubit>();
    final symbols = context.read<MarketCubit>().symbols;
    final alreadyAdded = watchlist.symbols.toSet();

    // Nothing left to pick: say so instead of opening an all-disabled list.
    if (alreadyAdded.length >= symbols.length) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('All stocks are already in this list')),
        );
      return;
    }

    final symbol = await showStockPickerDialog(
      context,
      symbols: symbols,
      alreadyAdded: alreadyAdded,
    );
    if (symbol != null) cubit.addSymbol(watchlistId, symbol);
  }

  void _remove(BuildContext context, String symbol, int index) {
    final cubit = context.read<WatchlistsCubit>();
    cubit.removeSymbol(watchlistId, symbol);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed $symbol'),
          // Undo re-inserts at the original index, not at the end.
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => cubit.addSymbol(watchlistId, symbol, index: index),
          ),
        ),
      );
  }

  void _openTrade(BuildContext context, String symbol) {
    context.push(AppRoutes.trade(symbol));
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<WatchlistsCubit, WatchlistsState, Watchlist?>(
      selector: (state) => state.byId(watchlistId),
      builder: (context, watchlist) {
        if (watchlist == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.search_off_rounded,
              message: 'Watchlist not found',
            ),
          );
        }
        final count = watchlist.symbols.length;
        return Scaffold(
          appBar: AppBar(
            title: Text(watchlist.name),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    '$count ${count == 1 ? 'stock' : 'stocks'} · '
                    'drag to reorder, swipe to remove',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addStock(context, watchlist),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add stock'),
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: watchlist.symbols.isEmpty
                ? const EmptyState(
                    key: ValueKey('empty'),
                    icon: Icons.playlist_add_rounded,
                    message: 'No stocks yet.\nTap "Add stock" to add one.',
                  )
                : ReorderableListView.builder(
                    key: const ValueKey('list'),
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
                    itemCount: watchlist.symbols.length,
                    proxyDecorator: _liftWhileDragging,
                    onReorder: (oldIndex, newIndex) {
                      // Flutter's newIndex counts the item still in its old slot.
                      if (newIndex > oldIndex) newIndex -= 1;
                      context.read<WatchlistsCubit>().moveSymbol(
                        watchlistId,
                        oldIndex,
                        newIndex,
                      );
                    },
                    itemBuilder: (context, index) {
                      final symbol = watchlist.symbols[index];
                      return Dismissible(
                        // Keyed by symbol (not index) so a row keeps its own
                        // price binding and drag state after a reorder.
                        key: ValueKey(symbol),
                        direction: DismissDirection.endToStart,
                        background: const _RemoveBackground(),
                        onDismissed: (_) => _remove(context, symbol, index),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: StockRow(
                            symbol: symbol,
                            index: index,
                            onTap: () => _openTrade(context, symbol),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  /// Lifts the dragged card with a soft shadow and teal outline.
  static Widget _liftWhileDragging(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = Curves.easeOut.transform(animation.value);
        return Transform.scale(
          scale: 1 + 0.02 * t,
          child: Material(
            color: Colors.transparent,
            elevation: 12 * t,
            shadowColor: AppColors.teal.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            child: child,
          ),
        );
      },
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.loss.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.loss.withValues(alpha: 0.4)),
        ),
        child: const Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_outline_rounded, color: AppColors.loss),
                SizedBox(width: 6),
                Text(
                  'Remove',
                  style: TextStyle(
                    color: AppColors.loss,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
