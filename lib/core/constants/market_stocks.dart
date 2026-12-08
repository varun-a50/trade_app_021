import '../value_objects/money.dart';

/// Immutable static metadata for one of the supported NSE equity symbols.
class StockMetadata {
  const StockMetadata({
    required this.symbol,
    required this.companyName,
    required this.sector,
    required this.initialPrice,
    required this.previousClose,
  });

  final String symbol;
  final String companyName;
  final String sector;
  final Money initialPrice;
  final Money previousClose;
}

/// Canonical catalog of the 10 supported stocks used across the entire app.
abstract final class MarketStocks {
  static const List<StockMetadata> all = [
    StockMetadata(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries Ltd.',
      sector: 'Energy',
      initialPrice: Money.fromPaise(294550),
      previousClose: Money.fromPaise(292800),
    ),
    StockMetadata(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      sector: 'IT',
      initialPrice: Money.fromPaise(412075),
      previousClose: Money.fromPaise(414500),
    ),
    StockMetadata(
      symbol: 'INFY',
      companyName: 'Infosys Ltd.',
      sector: 'IT',
      initialPrice: Money.fromPaise(186520),
      previousClose: Money.fromPaise(184950),
    ),
    StockMetadata(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank Ltd.',
      sector: 'Banking',
      initialPrice: Money.fromPaise(174280),
      previousClose: Money.fromPaise(175100),
    ),
    StockMetadata(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank Ltd.',
      sector: 'Banking',
      initialPrice: Money.fromPaise(129840),
      previousClose: Money.fromPaise(128400),
    ),
    StockMetadata(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      sector: 'Banking',
      initialPrice: Money.fromPaise(84265),
      previousClose: Money.fromPaise(83510),
    ),
    StockMetadata(
      symbol: 'ITC',
      companyName: 'ITC Ltd.',
      sector: 'FMCG',
      initialPrice: Money.fromPaise(48630),
      previousClose: Money.fromPaise(48890),
    ),
    StockMetadata(
      symbol: 'LT',
      companyName: 'Larsen & Toubro Ltd.',
      sector: 'Infra',
      initialPrice: Money.fromPaise(361890),
      previousClose: Money.fromPaise(359200),
    ),
    StockMetadata(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel Ltd.',
      sector: 'Telecom',
      initialPrice: Money.fromPaise(163415),
      previousClose: Money.fromPaise(162100),
    ),
    StockMetadata(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank Ltd.',
      sector: 'Banking',
      initialPrice: Money.fromPaise(117645),
      previousClose: Money.fromPaise(118200),
    ),
  ];

  static final Map<String, StockMetadata> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  /// All 10 ticker symbols in canonical display order.
  static List<String> get symbols =>
      all.map((stock) => stock.symbol).toList(growable: false);

  /// Looks up metadata for [symbol], throwing if unsupported.
  static StockMetadata bySymbol(String symbol) {
    final metadata = _bySymbol[symbol];
    if (metadata == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unsupported stock symbol');
    }
    return metadata;
  }

  /// Checks whether [symbol] belongs to the 10 supported stocks.
  static bool contains(String symbol) => _bySymbol.containsKey(symbol);
}
