import 'package:equatable/equatable.dart';

import '../../domain/entities/watchlist.dart';

class WatchlistsState extends Equatable {
  WatchlistsState({List<Watchlist> watchlists = const []})
    : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;

  Watchlist? byId(String id) {
    for (final w in watchlists) {
      if (w.id == id) return w;
    }
    return null;
  }

  @override
  List<Object?> get props => [watchlists];
}
