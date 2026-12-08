# Trade App 021

A simulated Indian equities trading mobile application built in **Flutter** following **Clean Architecture**, **SOLID**, and **DRY** principles with zero external backend dependencies.

## Features

1. **Live Prices Mimic (`Market` tab)**
   - Continuously streams simulated NSE ticks for 10 stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
   - Acts as the **single source of truth** across the entire application via per-symbol `ValueListenable<StockQuote>` streams.
   - Directional green/red flash animation isolated to each price badge (`PriceFlashBadge`) with tabular figures (`FontFeature.tabularFigures()`).
   - Configurable tick speed (`Slow 5/s`, `Normal 15/s`, `Fast 30/s`, `Stress 80/s`, or custom slider up to 100 ticks/sec overall) with live measured throughput.

2. **Multi-Watchlist Management (`Watchlists` tab)**
   - Create, rename, and delete multiple watchlists.
   - Add or toggle stocks from a picker showing all 10 available symbols.
   - Drag-and-drop reordering keyed by `(watchlistId, symbol)` so live price bindings stay exact across reorders.
   - Swipe-to-remove or tap remove; removed stocks immediately stop listening to ticks.
   - Empty states for both empty watchlists and zero-watchlist states.
   - Persisted across app restarts via `shared_preferences`.

3. **Buy/Sell Order Ticket & Wallet**
   - Pre-fills the selected stock when opened from Market, Watchlists, or Holdings.
   - Real-time updating LTP and projected order value (`quantity × LTP`) while the form is open.
   - Strict inline validation: blocks empty, zero, negative, or fractional quantities; checks available cash on Buy (`₹5,00,000.00` initial virtual wallet) and held shares on Sell.
   - Executes at the exact live LTP at submission, updates wallet balance & weighted average cost, records order history, and navigates to an Order Execution receipt.
   - Wallet balance, holdings, and order history persist across restarts.

4. **Live Holdings Portfolio (`Holdings` tab)**
   - Aggregate summary card at the top showing Total P&L (`₹` and `%`), Invested Value, Current Value, and Cash Balance—guaranteed to equal the exact sum of individual rows at every tick.
   - Live-updating holding rows (`symbol`, `qty`, `avg cost`, `LTP`, `current value`, `P&L ₹ & %`).
   - Dynamic sorting by **P&L** (default descending), **Current Value**, or **Symbol**, automatically reordering rows when live ticks cross ranks while keeping unaffected rows from full list re-renders.
   - Automatically removes a holding when quantity is sold down to zero.

## Architecture & Key Engineering Decisions

```text
lib/
├── main.dart                     # Entry point & TradeApp root
├── app/
│   ├── di/app_dependencies.dart  # Composition root (DIP)
│   └── shell/home_shell_page.dart
├── core/
│   ├── constants/market_stocks.dart
│   ├── theme/
│   ├── utils/indian_number_formatter.dart
│   ├── value_objects/money.dart  # Fixed-point integer paise VO (zero float drift)
│   └── widgets/                  # Shared EmptyStateView, PriceFlashBadge, StockAvatar
└── features/
    ├── market/                   # domain / data / presentation
    ├── watchlist/                # domain / data / presentation
    ├── trading/                  # domain / presentation
    └── portfolio/                # domain / data / presentation
```

- **Exact Money Math (`Money`)**: All prices, balances, and invested totals are stored in integer **paise** (`1 ₹ = 100 paise`), preventing IEEE-754 floating-point drift across multiplications and portfolio summations.
- **High-Frequency Rendering (50–100+ ticks/sec)**: `MockMarketFeedEngine` batches high-rate timers into frame-safe windows and notifies only the specific symbol's `ValueNotifier<StockQuote>`. Combined with `RepaintBoundary` and symbol-keyed `ValueListenableBuilder`s, scrolling and live updates stay smooth under stress loads.

## Running the App

Ensure Flutter (stable channel) is installed and a device/emulator is connected:

```bash
flutter pub get
flutter run
```

## Running Tests & Static Analysis

```bash
flutter analyze
flutter test
```
