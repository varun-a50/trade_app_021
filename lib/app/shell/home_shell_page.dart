import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/indian_number_formatter.dart';
import '../../features/market/presentation/pages/market_overview_page.dart';
import '../../features/market/presentation/widgets/tick_rate_sheet.dart';
import '../../features/portfolio/presentation/pages/holdings_page.dart';
import '../../features/trading/domain/repositories/portfolio_repository.dart';
import '../../features/trading/presentation/pages/order_ticket_page.dart';
import '../../features/trading/presentation/widgets/order_history_sheet.dart';
import '../../features/watchlist/presentation/pages/watchlist_page.dart';
import '../di/app_dependencies.dart';

/// Top-level navigation shell hosting Market, Watchlists, and Holdings tabs,
/// live wallet balance indicator, order history, and tick-rate tuner.
class HomeShellPage extends StatefulWidget {
  const HomeShellPage({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState extends State<HomeShellPage> {
  int _currentIndex = 0;

  static const List<String> _titles = [
    'Live Market',
    'Watchlists',
    'Holdings',
  ];

  void _openOrderTicket(String symbol) {
    final ticketController = widget.dependencies.createOrderTicketController(
      symbol: symbol,
    );
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            builder: (_) => OrderTicketPage(
              controller: ticketController,
              onNavigateToHoldings: () {
                if (mounted) {
                  setState(() => _currentIndex = 2);
                }
              },
            ),
          ),
        )
        .whenComplete(ticketController.dispose);
  }

  void _openOrderHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => OrderHistorySheet(
        portfolioRepository: widget.dependencies.portfolioRepository,
      ),
    );
  }

  void _openTickRateSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => TickRateSheet(
        controller: widget.dependencies.marketController,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          ValueListenableBuilder<PortfolioSnapshot>(
            valueListenable:
                widget.dependencies.portfolioRepository.snapshotListenable,
            builder: (context, snapshot, _) {
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 14,
                      color: AppColors.gain,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      IndianNumberFormatter.formatMoney(
                        snapshot.walletBalance,
                      ),
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          IconButton(
            onPressed: _openOrderHistory,
            tooltip: 'Order History',
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            onPressed: _openTickRateSheet,
            tooltip: 'Feed Speed',
            icon: const Icon(Icons.speed),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          MarketOverviewPage(
            controller: widget.dependencies.marketController,
            onSelectStock: _openOrderTicket,
          ),
          WatchlistPage(
            controller: widget.dependencies.watchlistController,
            onSelectStock: _openOrderTicket,
          ),
          HoldingsPage(
            controller: widget.dependencies.holdingsController,
            onSelectStock: _openOrderTicket,
            onExploreMarket: () => setState(() => _currentIndex = 0),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.show_chart_outlined),
            selectedIcon: Icon(Icons.show_chart),
            label: 'Market',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Watchlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Holdings',
          ),
        ],
      ),
    );
  }
}
