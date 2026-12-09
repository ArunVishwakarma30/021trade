import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/entities/price_tick.dart';
import '../../domain/entities/stock.dart';
import '../datasources/initial_stocks.dart';

/// Simulated market feed and the single source of truth for stock prices.
///
/// Each tick picks one random stock, moves its price by a small random
/// non-zero delta (integer paise, at most [maxDeltaBasisPoints] of the price)
/// and broadcasts a [PriceTick]. Every listener receives the same ticks, and
/// [stocks] always reflects the latest prices.
class MarketDataService {
  MarketDataService._internal({
    Random? random,
    double ticksPerSecond = defaultTicksPerSecond,
    this.maxDeltaBasisPoints = defaultMaxDeltaBasisPoints,
  }) : _random = random ?? Random(),
       _ticksPerSecond = _validateRate(ticksPerSecond) {
    _resetPrices();
  }

  static final MarketDataService instance = MarketDataService._internal();

  factory MarketDataService() => instance;

  /// A separate instance with injectable randomness, for tests only.
  @visibleForTesting
  factory MarketDataService.test({
    Random? random,
    double ticksPerSecond = defaultTicksPerSecond,
    int maxDeltaBasisPoints = defaultMaxDeltaBasisPoints,
  }) => MarketDataService._internal(
    random: random,
    ticksPerSecond: ticksPerSecond,
    maxDeltaBasisPoints: maxDeltaBasisPoints,
  );

  static const double defaultTicksPerSecond = 5;

  /// 10 bps = 0.1% of the current price.
  static const int defaultMaxDeltaBasisPoints = 10;

  final Random _random;
  final int maxDeltaBasisPoints;
  final StreamController<PriceTick> _controller =
      StreamController<PriceTick>.broadcast();
  final Map<String, Stock> _stocks = {};
  late final List<String> _symbols = List.unmodifiable(_stocks.keys);

  double _ticksPerSecond;
  Timer? _timer;

  /// Broadcast stream of price ticks. Safe to listen to from many places.
  Stream<PriceTick> get ticks => _controller.stream;

  /// Latest snapshot of all stocks, in the hardcoded order.
  List<Stock> get stocks => _symbols.map((s) => _stocks[s]!).toList();

  List<String> get symbols => _symbols;

  Stock? stockFor(String symbol) => _stocks[symbol];

  double get ticksPerSecond => _ticksPerSecond;

  bool get isRunning => _timer != null;

  /// Starts emitting ticks. Does nothing if already running.
  void start() {
    if (_timer != null || _controller.isClosed) return;
    _timer = Timer.periodic(_interval, (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Changes the tick rate, restarting the timer if it is running.
  set ticksPerSecond(double value) {
    _ticksPerSecond = _validateRate(value);
    if (isRunning) {
      stop();
      start();
    }
  }

  /// Stops the feed and closes the stream. The service cannot be restarted.
  Future<void> dispose() async {
    stop();
    await _controller.close();
  }

  Duration get _interval => Duration(
    microseconds: (Duration.microsecondsPerSecond / _ticksPerSecond).round(),
  );

  static double _validateRate(double value) {
    if (value <= 0 || value.isNaN || value.isInfinite) {
      throw ArgumentError.value(value, 'ticksPerSecond', 'must be > 0');
    }
    return value;
  }

  void _resetPrices() {
    _stocks
      ..clear()
      ..addAll({
        for (final e in kInitialStockPrices.entries)
          e.key: Stock(symbol: e.key, price: e.value, openPrice: e.value),
      });
  }

  void _tick() {
    final symbol = _symbols[_random.nextInt(_symbols.length)];
    final current = _stocks[symbol]!;

    final maxDelta = max(1, current.price * maxDeltaBasisPoints ~/ 10000);
    var delta = _random.nextInt(maxDelta) + 1; // 1..maxDelta
    if (_random.nextBool()) delta = -delta;
    final newPrice = max(1, current.price + delta);
    final change = newPrice - current.price;

    _stocks[symbol] = current.copyWith(price: newPrice, change: change);
    _controller.add(
      PriceTick(
        symbol: symbol,
        price: newPrice,
        change: change,
        timestamp: DateTime.now(),
      ),
    );
  }
}
