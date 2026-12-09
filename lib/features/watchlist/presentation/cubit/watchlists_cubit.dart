import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/watchlist.dart';
import 'watchlists_state.dart';

/// In-memory watchlists. Nothing is persisted yet.
class WatchlistsCubit extends Cubit<WatchlistsState> {
  WatchlistsCubit() : super(WatchlistsState());

  int _nextId = 1;

  /// Whether [name] (trimmed, case-insensitive) is already used by another list.
  bool isNameTaken(String name, {String? exceptId}) {
    final n = name.trim().toLowerCase();
    return state.watchlists.any(
      (w) => w.id != exceptId && w.name.toLowerCase() == n,
    );
  }

  /// Creates a watchlist and returns its id, or null if [name] is blank.
  String? create(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final id = 'wl_${_nextId++}';
    emit(
      WatchlistsState(
        watchlists: [
          ...state.watchlists,
          Watchlist(id: id, name: trimmed),
        ],
      ),
    );
    return id;
  }

  void rename(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _update(id, (w) => w.copyWith(name: trimmed));
  }

  void delete(String id) {
    emit(
      WatchlistsState(
        watchlists: state.watchlists.where((w) => w.id != id).toList(),
      ),
    );
  }

  /// Inserts [symbol] at [index] (default: end). Ignored if already present.
  void addSymbol(String id, String symbol, {int? index}) {
    _update(id, (w) {
      if (w.symbols.contains(symbol)) return w;
      final symbols = [...w.symbols];
      symbols.insert(
        (index ?? symbols.length).clamp(0, symbols.length),
        symbol,
      );
      return w.copyWith(symbols: symbols);
    });
  }

  void removeSymbol(String id, String symbol) {
    _update(
      id,
      (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()),
    );
  }

  /// Moves the item at [oldIndex] so it ends up at [newIndex] in the result.
  void moveSymbol(String id, int oldIndex, int newIndex) {
    _update(id, (w) {
      if (oldIndex < 0 || oldIndex >= w.symbols.length) return w;
      final symbols = [...w.symbols];
      final item = symbols.removeAt(oldIndex);
      symbols.insert(newIndex.clamp(0, symbols.length), item);
      return w.copyWith(symbols: symbols);
    });
  }

  void _update(String id, Watchlist Function(Watchlist) change) {
    emit(
      WatchlistsState(
        watchlists: [
          for (final w in state.watchlists) w.id == id ? change(w) : w,
        ],
      ),
    );
  }
}
