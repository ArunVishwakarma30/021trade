import 'package:equatable/equatable.dart';

import '../../../trade/domain/entities/holding.dart';
import '../../domain/entities/portfolio_position.dart';

/// Holdings sort options. P&L and Value sort descending, Symbol ascending.
enum PortfolioSort {
  pnl('P&L'),
  value('Value'),
  symbol('Symbol');

  const PortfolioSort(this.label);

  final String label;

  /// Whether the order depends on live prices.
  bool get isPriceDependent => this != symbol;
}

/// Holdings plus the latest price per held symbol. [order] is the displayed
/// row order, kept separately so prices can update without re-sorting.
class PortfolioState extends Equatable {
  PortfolioState({
    this.isLoading = true,
    Map<String, Holding> holdings = const {},
    Map<String, int> prices = const {},
    List<String> order = const [],
    this.sort = PortfolioSort.pnl,
  }) : holdings = Map.unmodifiable(holdings),
       prices = Map.unmodifiable(prices),
       order = List.unmodifiable(order);

  final bool isLoading;
  final Map<String, Holding> holdings;

  /// Latest LTP per symbol, in paise.
  final Map<String, int> prices;

  /// Display order of symbols.
  final List<String> order;

  final PortfolioSort sort;

  PortfolioPosition? position(String symbol) {
    final h = holdings[symbol];
    return h == null
        ? null
        : PortfolioPosition(holding: h, ltp: prices[symbol]);
  }

  Iterable<PortfolioPosition> get positions => holdings.values.map(
    (h) => PortfolioPosition(holding: h, ltp: prices[h.symbol]),
  );

  PortfolioSummary get summary => PortfolioSummary.of(positions);

  PortfolioState copyWith({
    bool? isLoading,
    Map<String, Holding>? holdings,
    Map<String, int>? prices,
    List<String>? order,
    PortfolioSort? sort,
  }) => PortfolioState(
    isLoading: isLoading ?? this.isLoading,
    holdings: holdings ?? this.holdings,
    prices: prices ?? this.prices,
    order: order ?? this.order,
    sort: sort ?? this.sort,
  );

  @override
  List<Object?> get props => [isLoading, holdings, prices, order, sort];
}
