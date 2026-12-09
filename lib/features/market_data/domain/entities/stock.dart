import 'package:equatable/equatable.dart';

/// A stock quote. All prices are integer paise (1 INR = 100 paise).
class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.price,
    required this.openPrice,
    this.change = 0,
  });

  final String symbol;

  /// Current price in paise.
  final int price;

  /// Price at the start of the session, in paise.
  final int openPrice;

  /// Change from the previous tick, in paise.
  final int change;

  /// Change since [openPrice], in paise.
  int get dayChange => price - openPrice;

  /// Change since [openPrice] as a percentage.
  double get dayChangePercent =>
      openPrice == 0 ? 0 : dayChange * 100 / openPrice;

  Stock copyWith({int? price, int? openPrice, int? change}) => Stock(
    symbol: symbol,
    price: price ?? this.price,
    openPrice: openPrice ?? this.openPrice,
    change: change ?? this.change,
  );

  @override
  List<Object?> get props => [symbol, price, openPrice, change];
}
