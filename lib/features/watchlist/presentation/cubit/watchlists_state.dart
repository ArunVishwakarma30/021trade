import 'package:equatable/equatable.dart';

import '../../domain/entities/watchlist.dart';

/// All watchlists in display order. Lists are wrapped unmodifiable so state
/// can only change through the cubit.
class WatchlistsState extends Equatable {
  WatchlistsState({
    List<Watchlist> watchlists = const [],
    this.isLoading = false,
  }) : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;

  /// True until the first load from the repository finishes.
  final bool isLoading;

  Watchlist? byId(int id) {
    for (final w in watchlists) {
      if (w.id == id) return w;
    }
    return null;
  }

  WatchlistsState copyWith({List<Watchlist>? watchlists, bool? isLoading}) =>
      WatchlistsState(
        watchlists: watchlists ?? this.watchlists,
        isLoading: isLoading ?? this.isLoading,
      );

  @override
  List<Object?> get props => [watchlists, isLoading];
}
