import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../../trade/domain/repositories/holdings_repository.dart';
import '../../domain/entities/portfolio_position.dart';
import 'portfolio_state.dart';

/// Holdings from [HoldingsRepository] valued with live prices from
/// [MarketCubit].
///
/// Values and P&L update on every tick. When sorting by P&L or value, the row
/// order is recomputed at most once per [resortInterval], so rows don't jump
/// around on every tick at high tick rates.
class PortfolioCubit extends Cubit<PortfolioState> {
  PortfolioCubit({
    required HoldingsRepository holdings,
    required MarketCubit market,
    this.resortInterval = const Duration(seconds: 1),
  }) : _holdings = holdings,
       super(PortfolioState(prices: _pricesOf(market.state))) {
    _marketSubscription = market.stream.listen(_onMarket);
  }

  final HoldingsRepository _holdings;
  final Duration resortInterval;
  late final StreamSubscription<MarketState> _marketSubscription;
  Timer? _resortTimer;

  static Map<String, int> _pricesOf(MarketState m) => {
    for (final e in m.stocks.entries) e.key: e.value.price,
  };

  Future<void> load() async {
    try {
      final list = await _holdings.getHoldings();
      if (isClosed) return;
      final holdings = {for (final h in list) h.symbol: h};
      final next = state.copyWith(isLoading: false, holdings: holdings);
      emit(next.copyWith(order: _sorted(next)));
    } catch (e, s) {
      appLogger.e('Failed to load holdings', error: e, stackTrace: s);
      if (!isClosed) emit(state.copyWith(isLoading: false));
    }
  }

  void setSort(PortfolioSort sort) {
    _resortTimer?.cancel();
    _resortTimer = null;
    final next = state.copyWith(sort: sort);
    emit(next.copyWith(order: _sorted(next)));
  }

  void _onMarket(MarketState market) {
    final changed = <String, int>{};
    for (final symbol in state.holdings.keys) {
      final price = market[symbol]?.price;
      if (price != null && price != state.prices[symbol]) {
        changed[symbol] = price;
      }
    }
    // Ignore ticks for symbols we don't hold.
    if (changed.isEmpty) return;
    emit(state.copyWith(prices: {...state.prices, ...changed}));
    if (state.sort.isPriceDependent) {
      _resortTimer ??= Timer(resortInterval, _resort);
    }
  }

  void _resort() {
    _resortTimer = null;
    if (isClosed) return;
    final order = _sorted(state);
    if (!_listEquals(order, state.order)) emit(state.copyWith(order: order));
  }

  static List<String> _sorted(PortfolioState s) {
    final positions = s.positions.toList();
    int bySymbol(PortfolioPosition a, PortfolioPosition b) =>
        a.symbol.compareTo(b.symbol);
    // Highest first; ties broken by symbol for a stable order.
    int desc(int a, int b, PortfolioPosition pa, PortfolioPosition pb) {
      final c = b.compareTo(a);
      return c != 0 ? c : bySymbol(pa, pb);
    }

    positions.sort(switch (s.sort) {
      PortfolioSort.symbol => bySymbol,
      PortfolioSort.pnl => (a, b) => desc(a.pnl, b.pnl, a, b),
      PortfolioSort.value => (a, b) => desc(
        a.currentValue,
        b.currentValue,
        a,
        b,
      ),
    });
    return [for (final p in positions) p.symbol];
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Future<void> close() async {
    _resortTimer?.cancel();
    await _marketSubscription.cancel();
    return super.close();
  }
}
