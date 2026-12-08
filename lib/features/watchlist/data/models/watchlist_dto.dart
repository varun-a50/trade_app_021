import '../../../../core/constants/market_stocks.dart';
import '../../domain/entities/watchlist.dart';

/// JSON data-transfer helper for persisting [Watchlist] entities locally.
abstract final class WatchlistDto {
  static Map<String, dynamic> toJson(Watchlist watchlist) {
    return {
      'id': watchlist.id,
      'name': watchlist.name,
      'symbols': watchlist.symbols,
    };
  }

  static Watchlist fromJson(Map<String, dynamic> json) {
    final rawSymbols = (json['symbols'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .where(MarketStocks.contains)
        .toList(growable: false);

    return Watchlist(
      id: json['id'] as String? ?? 'default',
      name: json['name'] as String? ?? 'Watchlist',
      symbols: rawSymbols,
    );
  }
}
