# 021 Trading App — Flutter take-home

A simulated stock trading app: watchlists, live prices from a mock feed, buy/sell market orders against a virtual wallet, and a live holdings/P&L view. Everything persists locally.

## Run

```bash
flutter create . --project-name trading_021   # first time only: generates android/ios/web folders
flutter pub get
flutter run          # any device / emulator
flutter test         # unit tests
```

Tested target: Flutter 3.22+ (Dart 3.3+). Only one dependency: `shared_preferences`.

## Features

| Area | What it does |
|---|---|
| Watchlists | Create, rename, delete (with confirm). Add stocks from a picker of the 10 available stocks, remove (button or swipe), drag to reorder. Empty states for "no watchlists" and "empty watchlist". A stock in several watchlists shows the same price everywhere. |
| Market | All 10 stocks with LTP, change vs previous close, green/red flash on every tick. |
| Feed settings | Tune icon on Market: slider 0–50 ticks/sec **per stock** (0–500/sec overall) plus presets. |
| Order ticket | Buy/Sell toggle, quantity input, live LTP and order value, available balance and held quantity. Inline validation: empty, zero, negative, decimal, non-numeric, too large, insufficient balance, selling more than held. Executes at the LTP at the moment of submit. Confirmation screen. |
| Holdings | Qty, avg cost, LTP, current value, P&L (₹ and %). Sort by P&L (default, high→low), symbol, or value; tap the active sort again to flip direction. Live re-sort as prices move. Summary card (invested, current, total P&L, wallet). |
| Orders | Order history and wallet balance. |
| Persistence | Watchlists, wallet, holdings and orders survive restarts. Corrupt or missing data falls back to defaults. |

Starting wallet: ₹10,00,000.

## Architecture

```
lib/
  core/      money.dart (integer-paise maths), storage.dart (KeyValueStore + SharedPreferences/in-memory)
  data/      stocks.dart (the 10 stocks), market_feed.dart (mock feed)
  models/    quote, watchlist, holding, order
  state/     watchlist_store.dart, portfolio_store.dart (ChangeNotifier)
  ui/        screens/ + widgets/price_widgets.dart
  app_scope.dart   InheritedWidget that hands feed + stores to the tree
```

No state-management package on purpose: `ChangeNotifier`, `ValueNotifier` and an `InheritedWidget` cover this cleanly and keep the rebuild story easy to reason about.

**Business logic is UI-free.** Order validation, execution, average cost and persistence live in `PortfolioStore` and are unit-tested without widgets. Storage is behind a `KeyValueStore` interface so tests use `MemoryStore`.

## Money and decimals

All money is stored as **integer paise** (`int`). No `double` is ever used for prices, values or P&L, so there is no floating-point drift (`0.1 + 0.2` problems).

- Order value = `qty × ltpPaise` (exact).
- Holding keeps `investedPaise` (total cost of shares still held). Average cost = `invested / qty`, rounded half-up **only for display**.
- On a partial sell, invested cost is reduced proportionally (`invested × soldQty / qty`, rounded), so the average cost of remaining shares stays the same.
- Percentages are computed in basis points with integer maths and rounded half away from zero.
- Display uses Indian digit grouping (₹10,00,000.00).

## Performance under fast ticks

- **One `ValueNotifier<Quote>` per symbol.** A tick for RELIANCE rebuilds only widgets showing RELIANCE, never whole lists or screens.
- Prices are rendered by small `ValueListenableBuilder` leaves; each row is wrapped in a `RepaintBoundary`.
- The flash is an `AnimationController` per price widget started from a listener (never from `build`).
- **A single 50 ms timer** drives the feed and carries fractional ticks between frames, so 500 ticks/sec overall costs one timer, not hundreds.
- Holdings re-sort is **throttled to ~4×/sec** and only calls `setState` when the row order actually changes. Price text inside rows still updates on every tick.
- Rows are keyed by symbol, so on reorder/re-sort a row's price binding moves with the row and never shows another stock's ticks.
- Tabs live in an `IndexedStack`; since rows read from the feed's notifiers, returning to a tab always shows current prices.

Check with Flutter DevTools → Performance overlay at the "Stress 20/s" preset (200 ticks/sec) or the slider at 50 (500/sec).

## Mock feed

Random walk of 1–4 ticks of ₹0.05 per update, with a slight pull back toward the previous close and a ±10% circuit band. `MarketFeed.tick(symbol, steps:)` makes tests deterministic.

## Tests

- `money_test.dart` — formatting, grouping, percent rounding, no drift.
- `portfolio_store_test.dart` — quantity parsing edge cases, execution at LTP, average cost, insufficient balance, sell-without-holding, partial/full sell, persistence, corrupt storage.
- `watchlist_store_test.dart` — CRUD, name validation, duplicates, reorder semantics, persistence.

## Trade-offs / what I'd do next

- Market orders only (no limit orders, brokerage or charges) as per scope.
- Orders execute synchronously against the local feed; with a real backend I'd add pending/rejected states and idempotency keys.
- Would add widget/golden tests for the ticket and holdings screens and an integration test that runs the stress preset and asserts frame times.

## Walkthrough video

See the link in the submission. It covers: watchlist CRUD and reorder → market and flashing prices → feed settings stress test → buy/sell with validation errors → holdings sorting and summary → kill and relaunch to show persistence.
