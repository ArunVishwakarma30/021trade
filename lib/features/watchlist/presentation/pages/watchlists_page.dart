import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../domain/entities/watchlist.dart';
import '../cubit/watchlists_cubit.dart';
import '../cubit/watchlists_state.dart';
import '../widgets/watchlist_name_dialog.dart';

enum _MenuAction { rename, delete }

class WatchlistsPage extends StatelessWidget {
  const WatchlistsPage({super.key});

  Future<void> _create(BuildContext context) async {
    final cubit = context.read<WatchlistsCubit>();
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      isNameTaken: cubit.isNameTaken,
    );
    if (name != null) cubit.create(name);
  }

  Future<void> _rename(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistsCubit>();
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
      isNameTaken: (n) => cubit.isNameTaken(n, exceptId: watchlist.id),
    );
    if (name != null) cubit.rename(watchlist.id, name);
  }

  Future<void> _delete(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text('"${watchlist.name}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) cubit.delete(watchlist.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlists'),
        actions: [
          IconButton(
            tooltip: 'Holdings',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => context.push(AppRoutes.portfolio),
          ),
          IconButton(
            tooltip: 'Market overview',
            icon: const Icon(Icons.show_chart),
            onPressed: () => context.push(AppRoutes.marketOverview),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context),
        icon: const Icon(Icons.add),
        label: const Text('New watchlist'),
      ),
      body: BlocBuilder<WatchlistsCubit, WatchlistsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.watchlists.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No watchlists yet.\nTap "New watchlist" to create one.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: state.watchlists.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final watchlist = state.watchlists[index];
              final count = watchlist.symbols.length;
              return ListTile(
                key: ValueKey(watchlist.id),
                title: Text(watchlist.name),
                subtitle: Text('$count ${count == 1 ? 'stock' : 'stocks'}'),
                onTap: () =>
                    context.push(AppRoutes.watchlistDetail(watchlist.id)),
                trailing: PopupMenuButton<_MenuAction>(
                  tooltip: 'Watchlist options',
                  onSelected: (action) => switch (action) {
                    _MenuAction.rename => _rename(context, watchlist),
                    _MenuAction.delete => _delete(context, watchlist),
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _MenuAction.rename,
                      child: Text('Rename'),
                    ),
                    PopupMenuItem(
                      value: _MenuAction.delete,
                      child: Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
