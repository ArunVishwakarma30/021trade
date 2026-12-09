import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/services/market_data_service.dart';
import '../../domain/entities/stock.dart';

class MarketState {
  const MarketState(this.stocks);

  /// Latest quote per symbol.
  final Map<String, Stock> stocks;

  Stock? operator [](String symbol) => stocks[symbol];
}

/// Exposes live prices from [MarketDataService] to the widget tree.
///
/// Starts the (shared) service if it isn't running yet. Closing the cubit only
/// cancels its subscription; it does not stop the service for other listeners.
class MarketCubit extends Cubit<MarketState> {
  MarketCubit(this._service) : super(MarketState(_snapshot(_service))) {
    _subscription = _service.ticks.listen(
      (_) => emit(MarketState(_snapshot(_service))),
    );
    _service.start();
  }

  final MarketDataService _service;
  late final StreamSubscription<void> _subscription;

  List<String> get symbols => _service.symbols;

  double get ticksPerSecond => _service.ticksPerSecond;

  /// Changes the shared feed's tick rate (affects every listener).
  void setTickRate(double ticksPerSecond) =>
      _service.ticksPerSecond = ticksPerSecond;

  static Map<String, Stock> _snapshot(MarketDataService service) => {
    for (final s in service.stocks) s.symbol: s,
  };

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
