import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_in.dart';
import '../../domain/entities/watchlist.dart';
import '../cubit/watchlists_cubit.dart';
import '../cubit/watchlists_state.dart';
import '../widgets/watchlist_name_dialog.dart';

enum _MenuAction { rename, delete }

/// Home screen: all watchlists with create, rename and delete. The AppBar
/// links to Holdings and the Market overview.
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
        icon: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.loss,
          size: 32,
        ),
        title: const Text('Delete watchlist?'),
        content: Text('"${watchlist.name}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.loss,
              foregroundColor: AppColors.background,
              minimumSize: const Size(88, 44),
            ),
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
    final theme = Theme.of(context);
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
            icon: const Icon(Icons.show_chart_rounded),
            onPressed: () => context.push(AppRoutes.marketOverview),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New watchlist'),
      ),
      body: BlocBuilder<WatchlistsCubit, WatchlistsState>(
        builder: (context, state) {
          final Widget body;
          if (state.isLoading) {
            body = const Center(child: CircularProgressIndicator());
          } else if (state.watchlists.isEmpty) {
            body = const EmptyState(
              icon: Icons.bookmark_add_outlined,
              message: 'No watchlists yet.\nTap "New watchlist" to create one.',
            );
          } else {
            body = ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
              itemCount: state.watchlists.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final watchlist = state.watchlists[index];
                final count = watchlist.symbols.length;
                return FadeIn(
                  key: ValueKey(watchlist.id),
                  delay: Duration(milliseconds: 40 * index.clamp(0, 8)),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.bookmarks_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        watchlist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '$count ${count == 1 ? 'stock' : 'stocks'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      onTap: () =>
                          context.push(AppRoutes.watchlistDetail(watchlist.id)),
                      trailing: PopupMenuButton<_MenuAction>(
                        tooltip: 'Watchlist options',
                        icon: const Icon(Icons.more_vert_rounded),
                        onSelected: (action) => switch (action) {
                          _MenuAction.rename => _rename(context, watchlist),
                          _MenuAction.delete => _delete(context, watchlist),
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: _MenuAction.rename,
                            child: _MenuRow(
                              icon: Icons.edit_outlined,
                              label: 'Rename',
                            ),
                          ),
                          PopupMenuItem(
                            value: _MenuAction.delete,
                            child: _MenuRow(
                              icon: Icons.delete_outline_rounded,
                              label: 'Delete',
                              destructive: true,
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
          // Cross-fade between loading, empty and list states. The key only
          // changes between those states, so ordinary list updates don't fade.
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(
                state.isLoading
                    ? 'loading'
                    : state.watchlists.isEmpty
                    ? 'empty'
                    : 'list',
              ),
              child: body,
            ),
          );
        },
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.loss : AppColors.text;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }
}
