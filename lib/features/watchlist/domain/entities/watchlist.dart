/// Immutable user-defined watchlist containing an ordered list of stock symbols.
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required List<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({
    String? id,
    String? name,
    List<String>? symbols,
  }) {
    return Watchlist(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
    );
  }
}
