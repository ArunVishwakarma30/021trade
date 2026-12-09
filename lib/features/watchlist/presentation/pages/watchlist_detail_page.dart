import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../domain/entities/watchlist.dart';
import '../cubit/watchlists_cubit.dart';
import '../cubit/watchlists_state.dart';
import '../widgets/stock_picker_dialog.dart';
import '../widgets/stock_row.dart';

class WatchlistDetailPage extends StatelessWidget {
  const WatchlistDetailPage({super.key, required this.watchlistId});

  final int watchlistId;

  Future<void> _addStock(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistsCubit>();
    final symbols = context.read<MarketCubit>().symbols;
    final alreadyAdded = watchlist.symbols.toSet();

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
            body: const Center(child: Text('Watchlist not found')),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(watchlist.name)),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addStock(context, watchlist),
            icon: const Icon(Icons.add),
            label: const Text('Add stock'),
          ),
          body: watchlist.symbols.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No stocks yet.\nTap "Add stock" to add one.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: watchlist.symbols.length,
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
                      key: ValueKey(symbol),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                      onDismissed: (_) => _remove(context, symbol, index),
                      child: StockRow(
                        symbol: symbol,
                        index: index,
                        onTap: () => _openTrade(context, symbol),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
