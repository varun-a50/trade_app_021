# Architecture & Technical Decisions (`trade_app_021`)

This document explains what was built, how data is persisted, how state is managed without third-party state management libraries, why Dart Isolates were not needed, and how Clean Architecture, SOLID, and DRY principles are structured across the project.

---

## 1. What We Have Built

`trade_app_021` is a simulated Indian equity trading application built in Flutter with no real backend, powered by a single mock market-data feed across 10 NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).

### Implemented Features
1. **Live Prices Mimic (`Market` tab)**
   - Real-time ticking market feed via `MockMarketFeedEngine` (5-paisa `₹0.05` tick increments, mean-reverting random walk).
   - Configurable tick rates (`Slow 5/s`, `Normal 15/s`, `Fast 30/s`, `Stress 80/s`, and slider up to `100/s`) with live measured throughput (`ticks/s`) and pause/resume controls.
   - Per-row directional green/red flash animation isolated inside `PriceFlashBadge` with tabular numerals (`FontFeature.tabularFigures()`).
2. **Multi-Watchlist Management (`Watchlists` tab)**
   - Create, rename, and delete multiple watchlists.
   - Add/remove stocks via a 10-stock picker (`StockPickerSheet`).
   - Drag-and-drop reordering (`ReorderableListView.builder`) keyed by `'${watchlistId}_$symbol'` so live price bindings stay accurate during and after reordering.
   - Swipe-to-dismiss or button removal, empty states, and tap-to-open Buy/Sell Ticket.
3. **Buy/Sell Order Ticket & Wallet**
   - Pre-filled stock when opened from Market, Watchlists, or Holdings (with a stock switcher dropdown).
   - Real-time updating LTP and projected order value (`quantity × LTP`) while the ticket is open.
   - Strict inline validation rejecting empty, zero, negative, or fractional quantities, insufficient wallet cash on `BUY` (initial balance `₹5,00,000.00`), and insufficient held shares on `SELL`.
   - Executes at the exact live LTP at submission, updates wallet balance & weighted average cost, records orders, and navigates to `OrderConfirmationPage` (with an `OrderHistorySheet` accessible from the app bar).
4. **Live Holdings Portfolio (`Holdings` tab)**
   - Top `PortfolioSummaryCard` showing Total P&L (`₹` and `%`), Total Invested, Current Value, and Cash Balance—mathematically equal to the exact sum of individual rows at every tick.
   - Live-updating `HoldingRow` cards (`symbol`, `qty`, `avg cost`, `LTP`, `current value`, `P&L ₹ & %`), removing a holding automatically when sold down to `0`.
   - Dynamic sorting by **P&L** (default descending), **Current Value**, or **Symbol**, automatically reordering rows if live ticks cross ranks.
5. **Verification & Build Fixes**
   - `16/16` unit and widget tests covering `Money` math, `MockMarketFeedEngine`, `ManageWatchlistsUseCase`, `PlaceOrderUseCase`, `PortfolioCalculator`, persistence, and end-to-end UI flows.
   - Aligned Android Gradle (`9.5.0`) and AGP (`8.13.1`) for clean debug APK builds (`flutter build apk --debug`).

---

## 2. What Database We Used

We **did not use a relational or NoSQL database** (such as SQLite, Drift, Isar, or Hive). Instead, we used **`shared_preferences`** (`^2.3.3` in `pubspec.yaml`), which wraps each platform's native key-value store:
- **Android**: `SharedPreferences` (XML)
- **iOS / macOS**: `NSUserDefaults`
- **Windows / Linux**: Local JSON preferences file
- **Web**: `localStorage`

### Why `shared_preferences`?
- **Zero extra setup**: Runs immediately with `flutter pub get && flutter run` on every platform without native binary compilation, schema migrations, or code generation.
- **Right-sized for the data volume**: The app tracks 10 stocks, a handful of watchlists, up to 10 open holdings, and local order records—easily fitting in a lightweight JSON payload.
- **Swappable**: Persistence is hidden behind domain repository interfaces (`WatchlistRepository` and `PortfolioRepository`), so migrating to SQLite/Drift later only touches the `data/` layer.

---

## 3. How We Are Storing Data

Domain entities are converted via dedicated Data Transfer Objects (`WatchlistDto`, `PortfolioSnapshotDto`) into JSON strings and primitive values stored under versioned keys in `SharedPreferences`:

| Feature | Repository Class | Storage Keys | Stored Format |
| :--- | :--- | :--- | :--- |
| **Market Feed** | `MarketFeedRepositoryImpl` | `market_tick_rate_per_stock_v1` | `double` (ticks/sec per stock) |
| **Watchlists** | `LocalWatchlistRepository` | `watchlists_data_v1`, `watchlists_initialized_v1` | JSON array of `{id, name, symbols}` + `bool` first-launch flag |
| **Portfolio & Orders** | `LocalPortfolioRepository` | `portfolio_snapshot_v1` | JSON object `{walletBalancePaise, holdings, orders}` |

### Key Storage Design Details
- **Exact integer money persistence**: All monetary values (`walletBalancePaise`, `totalInvestedPaise`, `executionPricePaise`, `totalValuePaise`) are persisted as integer **paise** (`1 INR = 100 paise`), matching the `Money` value object so rounding errors never occur across app restarts.
- **First-launch vs. empty-state distinction**: `watchlists_initialized_v1` ensures the default `"Nifty Core"` watchlist is seeded only once on first launch. If a user deletes all watchlists, `[]` is preserved across restarts instead of re-seeding defaults.
- **Defensive deserialization**: Unknown stock symbols or malformed records are filtered out safely during `fromJson` parsing.

---

## 4. How We Are Managing State

State is managed using Flutter's built-in reactive primitives—**`ValueNotifier<T>`**, **`ValueListenable<T>`**, **`ChangeNotifier`**, **`ValueListenableBuilder`**, and **`ListenableBuilder`**—assembled in `AppDependencies` (`lib/app/di/app_dependencies.dart`).

### Per-Feature State Flow
- **Live Market Feed (Single Source of Truth)**:
  - `MockMarketFeedEngine` owns a `Map<String, ValueNotifier<StockQuote>>` (one notifier per stock symbol).
  - `MarketQuoteTile`, `WatchlistQuoteRow`, `HoldingRow`, and `OrderTicketPage` each subscribe **only** to `quoteListenable(symbol)` via `ValueListenableBuilder<StockQuote>`.
  - When `RELIANCE` ticks, only `RELIANCE`'s widgets rebuild—`TCS` and parent `ListView`s stay untouched.
- **Watchlists**:
  - `WatchlistController` (`ChangeNotifier`) holds the active watchlist selection and list mutations, delegating pure updates to `ManageWatchlistsUseCase` and persisting via `WatchlistRepository`.
- **Trading & Wallet**:
  - `LocalPortfolioRepository` exposes a `ValueListenable<PortfolioSnapshot>` (`ValueNotifier`) observed by the app bar wallet pill, `OrderTicketPage`, `OrderHistorySheet`, and `HoldingsController`.
- **Holdings Live Valuation & Sorting**:
  - `HoldingsController` subscribes only to `quoteListenable(symbol)` for **currently held** symbols (attaching/detaching listeners automatically when positions open or close to zero).
  - It exposes separate `orderedHoldingsListenable` and `summaryListenable` notifiers:
    - `summaryListenable` updates `PortfolioSummaryCard` on every tick of a held stock.
    - `orderedHoldingsListenable` emits a new list **only when holding quantities change or the sorted symbol order actually flips** (e.g., a stock overtaking another in P&L), avoiding unnecessary `ListView` rebuilds on routine price ticks.

---

## 5. Why We Have Not Used Any State Management Library

No third-party state management library (Riverpod, Bloc, Provider, GetX, MobX) was added to `pubspec.yaml` for four deliberate reasons:

1. **Surgical O(1) Rebuild Control**: Per-symbol `ValueNotifier<StockQuote>` + `ValueListenableBuilder` naturally scopes rebuilds to individual stock rows under 50–100+ ticks/sec stress loads without selector overhead or provider-tree diffing.
2. **Zero Setup & Zero Code-Gen**: Avoiding `build_runner` or heavy package graphs keeps `flutter pub get && flutter run` fast and compatible across Flutter channels.
3. **Zero Framework Lock-In in Domain**: Business rules in `ManageWatchlistsUseCase`, `PlaceOrderUseCase`, and `PortfolioCalculator` are plain Dart classes with no dependency on any UI state package.
4. **High Readability**: Standard Flutter `ChangeNotifier` and `ValueNotifier` APIs require no custom DSL, making the code immediately approachable for any reviewer.

---

## 6. Have We Used Isolates?

**No — Dart Isolates are not used**, by design.

### Why Isolates Were Not Needed
- **Microsecond tick computation**: `MockMarketFeedEngine` simulates 10 stocks using simple integer arithmetic and `Random` calls. Even at `80–100 ticks/sec`, generating ticks takes microseconds of CPU time per frame.
- **Frame-safe timer batching**: Instead of running 10 separate timers or flooding the event loop, `MockMarketFeedEngine` caps its `Timer.periodic` interval at a minimum of `20 ms` (50 Hz) and batches multiple symbol ticks per fire at high rates.
- **No heavy payload parsing**: Local JSON payloads for watchlists and portfolio snapshots are tiny (a few kilobytes), parsing in well under 1 ms.
- **Avoided serialization overhead**: Moving a 10-stock random walk into a background `Isolate` would introduce `SendPort`/`ReceivePort` message allocation and copying overhead on every tick for no measurable gain.

### When We Would Add an Isolate
If the app evolved to ingest thousands of symbols over a real WebSocket binary feed, run heavy technical indicator math over large historical candle datasets, or parse multi-megabyte files, offloading feed decoding/aggregation via `Isolate.spawn` or `Isolate.run` would be appropriate.

---

## 7. What Architecture We Have Used

We used **Feature-First Clean Architecture** combined with **SOLID** and **DRY** principles.

### Folder Structure
```text
lib/
├── main.dart                          # Entry point & root TradeApp widget
├── app/
│   ├── di/app_dependencies.dart       # Composition root (Dependency Inversion)
│   └── shell/home_shell_page.dart     # Bottom-nav shell & global actions
├── core/
│   ├── constants/market_stocks.dart   # Canonical 10 NSE symbols & base prices
│   ├── theme/                         # AppColors & dark Material 3 AppTheme
│   ├── utils/indian_number_formatter.dart
│   ├── value_objects/money.dart       # Immutable integer-paise Money VO
│   └── widgets/                       # EmptyStateView, PriceFlashBadge, StockAvatar
└── features/
    ├── market/                        # domain / data / presentation
    ├── watchlist/                     # domain / data / presentation
    ├── trading/                       # domain / presentation
    └── portfolio/                     # domain / data / presentation
```

### How SOLID & DRY Are Applied
- **Single Responsibility (SRP)**: Domain calculations (`PortfolioCalculator`), order validation/execution (`PlaceOrderUseCase`), watchlist mutations (`ManageWatchlistsUseCase`), DTO mapping (`WatchlistDto`, `PortfolioSnapshotDto`), and UI widgets each have one clear job.
- **Open/Closed (OCP)**: `PortfolioCalculator` supports new `HoldingsSortField` options cleanly; new persistence backends can be introduced without altering domain use cases or controllers.
- **Liskov Substitution (LSP)**: Repository interfaces (`MarketFeedRepository`, `WatchlistRepository`, `PortfolioRepository`) can be swapped with in-memory or remote implementations transparently in production or tests.
- **Interface Segregation (ISP)**: Each feature exposes focused contracts (`MarketFeedRepository` for quotes, `WatchlistRepository` for watchlists, `PortfolioRepository` for wallet/holdings/orders).
- **Dependency Inversion (DIP)**: `Presentation → Domain ← Data`. Controllers and use cases depend only on abstract repository interfaces wired in `AppDependencies`.
- **DRY**: Shared `Money` arithmetic, `IndianNumberFormatter`, `EmptyStateView`, `PriceFlashBadge`, `StockAvatar`, and `MarketQuoteTile` (reused by both Market Overview and Watchlist rows) eliminate duplicated logic across features.
