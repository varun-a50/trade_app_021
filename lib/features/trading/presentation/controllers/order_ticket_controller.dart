import 'package:flutter/foundation.dart';

import '../../../../core/value_objects/money.dart';
import '../../../market/domain/entities/stock_quote.dart';
import '../../../market/domain/repositories/market_feed_repository.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../../domain/entities/order_side.dart';
import '../../domain/entities/trade_validation_error.dart';
import '../../domain/repositories/portfolio_repository.dart';
import '../../domain/usecases/place_order_usecase.dart';

/// Controller managing reactive live-quote binding and inline validation for
/// the Buy/Sell order ticket.
class OrderTicketController extends ChangeNotifier {
  OrderTicketController({
    required String initialSymbol,
    OrderSide initialSide = OrderSide.buy,
    required MarketFeedRepository feedRepository,
    required PortfolioRepository portfolioRepository,
    required PlaceOrderUseCase placeOrderUseCase,
  })  : _symbol = initialSymbol,
        _side = initialSide,
        _feedRepository = feedRepository,
        _portfolioRepository = portfolioRepository,
        _placeOrderUseCase = placeOrderUseCase;

  final MarketFeedRepository _feedRepository;
  final PortfolioRepository _portfolioRepository;
  final PlaceOrderUseCase _placeOrderUseCase;

  String _symbol;
  OrderSide _side;
  String _rawQuantity = '1';
  bool _hasInteracted = false;
  bool _isSubmitting = false;
  String? _submissionError;

  String get symbol => _symbol;
  OrderSide get side => _side;
  String get rawQuantity => _rawQuantity;
  bool get hasInteracted => _hasInteracted;
  bool get isSubmitting => _isSubmitting;
  String? get submissionError => _submissionError;

  ValueListenable<StockQuote> get quoteListenable =>
      _feedRepository.quoteListenable(_symbol);

  ValueListenable<PortfolioSnapshot> get portfolioListenable =>
      _portfolioRepository.snapshotListenable;

  StockQuote get currentQuote => _feedRepository.currentQuote(_symbol);
  PortfolioSnapshot get currentPortfolio =>
      _portfolioRepository.currentSnapshot;

  Holding? get currentHolding => currentPortfolio.holdingFor(_symbol);
  int get heldQuantity => currentPortfolio.heldQuantityFor(_symbol);
  Money get walletBalance => currentPortfolio.walletBalance;

  int maxBuyQuantity(Money ltp) {
    if (ltp.paise <= 0) return 0;
    return walletBalance.paise ~/ ltp.paise;
  }

  void setSymbol(String newSymbol) {
    if (_symbol == newSymbol) return;
    _symbol = newSymbol;
    _submissionError = null;
    notifyListeners();
  }

  void setSide(OrderSide newSide) {
    if (_side == newSide) return;
    _side = newSide;
    _submissionError = null;
    notifyListeners();
  }

  void setRawQuantity(String value) {
    _rawQuantity = value;
    _hasInteracted = true;
    _submissionError = null;
    notifyListeners();
  }

  OrderValidationResult validateFor({
    required Money ltp,
    required PortfolioSnapshot snapshot,
  }) {
    return _placeOrderUseCase.validate(
      symbol: _symbol,
      side: _side,
      rawQuantity: _rawQuantity,
      ltp: ltp,
      walletBalance: snapshot.walletBalance,
      heldQuantity: snapshot.heldQuantityFor(_symbol),
    );
  }

  Future<PlaceOrderOutcome> submit() async {
    _hasInteracted = true;
    _isSubmitting = true;
    _submissionError = null;
    notifyListeners();

    final outcome = await _placeOrderUseCase.execute(
      symbol: _symbol,
      side: _side,
      rawQuantity: _rawQuantity,
    );

    _isSubmitting = false;
    if (!outcome.isSuccess) {
      _submissionError = outcome.errorMessage;
    }
    notifyListeners();
    return outcome;
  }
}
