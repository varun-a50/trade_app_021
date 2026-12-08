import 'package:shared_preferences/shared_preferences.dart';

import '../../features/market/data/datasources/mock_market_feed_engine.dart';
import '../../features/market/data/repositories/market_feed_repository_impl.dart';
import '../../features/market/domain/repositories/market_feed_repository.dart';
import '../../features/market/presentation/controllers/market_controller.dart';
import '../../features/portfolio/data/repositories/local_portfolio_repository.dart';
import '../../features/portfolio/presentation/controllers/holdings_controller.dart';
import '../../features/trading/domain/entities/order_side.dart';
import '../../features/trading/domain/repositories/portfolio_repository.dart';
import '../../features/trading/domain/usecases/place_order_usecase.dart';
import '../../features/trading/presentation/controllers/order_ticket_controller.dart';
import '../../features/watchlist/data/repositories/local_watchlist_repository.dart';
import '../../features/watchlist/domain/repositories/watchlist_repository.dart';
import '../../features/watchlist/presentation/controllers/watchlist_controller.dart';

/// Composition root assembling repositories, use cases, and controllers
/// according to the Dependency Inversion Principle.
class AppDependencies {
  AppDependencies._({
    required this.marketFeedRepository,
    required this.watchlistRepository,
    required this.portfolioRepository,
    required this.placeOrderUseCase,
    required this.marketController,
    required this.watchlistController,
    required this.holdingsController,
  });

  final MarketFeedRepository marketFeedRepository;
  final WatchlistRepository watchlistRepository;
  final PortfolioRepository portfolioRepository;
  final PlaceOrderUseCase placeOrderUseCase;

  final MarketController marketController;
  final WatchlistController watchlistController;
  final HoldingsController holdingsController;

  /// Initializes all persisted stores and starts the single mock market feed.
  static Future<AppDependencies> bootstrap({
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();

    final feedEngine = MockMarketFeedEngine();
    final marketFeedRepo = MarketFeedRepositoryImpl(
      engine: feedEngine,
      preferences: prefs,
    )..initialize();

    final watchlistRepo = LocalWatchlistRepository(preferences: prefs);
    final portfolioRepo = LocalPortfolioRepository(preferences: prefs);

    final placeOrderUseCase = PlaceOrderUseCase(
      feedRepository: marketFeedRepo,
      portfolioRepository: portfolioRepo,
    );

    final marketController = MarketController(feedRepository: marketFeedRepo);
    final watchlistController = WatchlistController(
      repository: watchlistRepo,
      feedRepository: marketFeedRepo,
    );

    await Future.wait([
      watchlistController.load(),
      portfolioRepo.load(),
    ]);

    final holdingsController = HoldingsController(
      portfolioRepository: portfolioRepo,
      feedRepository: marketFeedRepo,
    );

    return AppDependencies._(
      marketFeedRepository: marketFeedRepo,
      watchlistRepository: watchlistRepo,
      portfolioRepository: portfolioRepo,
      placeOrderUseCase: placeOrderUseCase,
      marketController: marketController,
      watchlistController: watchlistController,
      holdingsController: holdingsController,
    );
  }

  /// Creates a fresh scoped controller for the Buy/Sell order ticket.
  OrderTicketController createOrderTicketController({
    required String symbol,
    OrderSide initialSide = OrderSide.buy,
  }) {
    return OrderTicketController(
      initialSymbol: symbol,
      initialSide: initialSide,
      feedRepository: marketFeedRepository,
      portfolioRepository: portfolioRepository,
      placeOrderUseCase: placeOrderUseCase,
    );
  }

  void dispose() {
    holdingsController.dispose();
    watchlistController.dispose();
    marketFeedRepository.dispose();
  }
}
