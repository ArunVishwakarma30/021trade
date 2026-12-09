import 'package:equatable/equatable.dart';

import '../../../trade/domain/entities/holding.dart';

/// A holding valued at the live price. All amounts are integer paise.
class PortfolioPosition extends Equatable {
  const PortfolioPosition({required this.holding, required this.ltp});

  final Holding holding;

  /// Last traded price; null if no quote is available.
  final int? ltp;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  int get avgCost => holding.avgCost;

  int get invested => quantity * avgCost;

  /// Falls back to [invested] when there is no quote, so P&L reads as 0.
  int get currentValue => ltp == null ? invested : quantity * ltp!;

  int get pnl => currentValue - invested;

  double get pnlPercent => invested == 0 ? 0 : pnl * 100 / invested;

  @override
  List<Object?> get props => [holding, ltp];
}

class PortfolioSummary extends Equatable {
  const PortfolioSummary({required this.invested, required this.currentValue});

  factory PortfolioSummary.of(Iterable<PortfolioPosition> positions) {
    var invested = 0;
    var value = 0;
    for (final p in positions) {
      invested += p.invested;
      value += p.currentValue;
    }
    return PortfolioSummary(invested: invested, currentValue: value);
  }

  final int invested;
  final int currentValue;

  int get pnl => currentValue - invested;
  double get pnlPercent => invested == 0 ? 0 : pnl * 100 / invested;

  @override
  List<Object?> get props => [invested, currentValue];
}
