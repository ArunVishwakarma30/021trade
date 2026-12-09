import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import 'watchlists_state.dart';

/// Watchlists backed by [WatchlistRepository].
///
/// Edits update the state right away (optimistic) and are then written to the
/// repository one at a time, in call order. If a write fails, the state is
/// reloaded from the repository so it matches what was actually saved.
class WatchlistsCubit extends Cubit<WatchlistsState> {
  WatchlistsCubit(this._repository) : super(WatchlistsState(isLoading: true));

  final WatchlistRepository _repository;

  /// Tail of the serial write queue.
  Future<void> _queue = Future.value();

  /// Loads all watchlists from the repository.
  Future<void> load() async {
    try {
      final watchlists = await _enqueue(_repository.getWatchlists);
      if (!isClosed) emit(WatchlistsState(watchlists: watchlists));
    } catch (e, s) {
      appLogger.e('Failed to load watchlists', error: e, stackTrace: s);
      if (!isClosed) emit(state.copyWith(isLoading: false));
    }
  }

  /// Whether [name] (trimmed, case-insensitive) is already used by another list.
  bool isNameTaken(String name, {int? exceptId}) {
    final n = name.trim().toLowerCase();
    return state.watchlists.any(
      (w) => w.id != exceptId && w.name.toLowerCase() == n,
    );
  }

  /// Creates a watchlist and returns its id, or null if [name] is blank or
  /// saving failed.
  Future<int?> create(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    try {
      final created = await _enqueue(
        () => _repository.createWatchlist(trimmed),
      );
      if (!isClosed) {
        emit(state.copyWith(watchlists: [...state.watchlists, created]));
      }
      return created.id;
    } catch (e, s) {
      appLogger.e('Failed to create watchlist', error: e, stackTrace: s);
      return null;
    }
  }

  Future<void> rename(int id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || state.byId(id) == null) return;
    _update(id, (w) => w.copyWith(name: trimmed));
    await _persist(() => _repository.renameWatchlist(id, trimmed));
  }

  Future<void> delete(int id) async {
    if (state.byId(id) == null) return;
    emit(
      state.copyWith(
        watchlists: state.watchlists.where((w) => w.id != id).toList(),
      ),
    );
    await _persist(() => _repository.deleteWatchlist(id));
  }

  /// Inserts [symbol] at [index] (default: end). Ignored if already present.
  Future<void> addSymbol(int id, String symbol, {int? index}) async {
    final w = state.byId(id);
    if (w == null || w.symbols.contains(symbol)) return;
    final position = (index ?? w.symbols.length).clamp(0, w.symbols.length);
    _update(
      id,
      (w) => w.copyWith(symbols: [...w.symbols]..insert(position, symbol)),
    );
    await _persist(() => _repository.addStock(id, symbol, position));
  }

  Future<void> removeSymbol(int id, String symbol) async {
    final w = state.byId(id);
    if (w == null || !w.symbols.contains(symbol)) return;
    _update(
      id,
      (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()),
    );
    await _persist(() => _repository.removeStock(id, symbol));
  }

  /// Moves the item at [oldIndex] so it ends up at [newIndex] in the result.
  Future<void> moveSymbol(int id, int oldIndex, int newIndex) async {
    final w = state.byId(id);
    if (w == null || oldIndex < 0 || oldIndex >= w.symbols.length) return;
    final symbols = [...w.symbols];
    final item = symbols.removeAt(oldIndex);
    symbols.insert(newIndex.clamp(0, symbols.length), item);
    _update(id, (w) => w.copyWith(symbols: symbols));
    await _persist(() => _repository.reorderStocks(id, symbols));
  }

  void _update(int id, Watchlist Function(Watchlist) change) {
    emit(
      state.copyWith(
        watchlists: [
          for (final w in state.watchlists) w.id == id ? change(w) : w,
        ],
      ),
    );
  }

  Future<void> _persist(Future<void> Function() write) async {
    try {
      await _enqueue(write);
    } catch (e, s) {
      appLogger.e('Failed to save watchlist change', error: e, stackTrace: s);
      await load();
    }
  }

  /// Runs [op] after every previously queued operation has finished.
  Future<T> _enqueue<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
