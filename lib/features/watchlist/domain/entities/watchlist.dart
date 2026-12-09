import 'package:equatable/equatable.dart';

/// A named, ordered list of stock symbols. Symbols are unique within a list.
class Watchlist extends Equatable {
  Watchlist({
    required this.id,
    required this.name,
    List<String> symbols = const [],
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
    id: id,
    name: name ?? this.name,
    symbols: symbols ?? this.symbols,
  );

  @override
  List<Object?> get props => [id, name, symbols];
}
