# Trading App (Flutter)

A simulated trading app built with Flutter: live watchlists, a market overview, a Buy/Sell ticket and a portfolio with live P&L. There is **no real backend**. A mock market-data feed produces the prices and is the single source of price data for the whole app.

**Walkthrough video:** [Watch the demo on Google Drive](https://drive.google.com/file/d/1YsRtjiyPCcUrI3OnDheYl62v-wYVAfNd/view?usp=sharing)

## Run it

Requires the Flutter stable channel.

```bash
flutter pub get && flutter run
```

On Windows PowerShell versions that don't accept `&&`, run the two commands on separate lines. To run in Chrome: `flutter run -d chrome`.

```bash
flutter test      # unit tests
flutter analyze   # static analysis
```

For a realistic performance check, use a physical device or emulator in profile mode (`flutter run --profile`). Debug mode, and Chrome in particular, is much slower than a real build.

## Features

| Tab / screen | What it does |
|---|---|
| **Watchlist** | Multiple watchlists: create, rename, delete. Add stocks from a picker of the 10 stocks, drag to reorder, swipe to remove (with Undo). Live prices in every row. Empty states. Saved across restarts. Tapping a row opens the ticket. |
| **Market** | Live prices for all 10 stocks (symbol, LTP, change, change %) with a green/red flash on each tick. A control switches the tick rate, including a stress setting. |
| **Buy/Sell ticket** | Market order for one stock. Pre-filled from watchlist, market or holdings rows. Live LTP and projected order value. Inline validation. Confirmation screen on success. |
| **Holdings** | Positions with qty, avg cost, LTP, current value and P&L (₹ and %). Sort by P&L (default, descending), value or symbol. Summary of invested, current value and total P&L. Wallet balance, order history, empty state. |

Stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK. The wallet starts at ₹10,00,000.

### Using the demo controls
- **Tick rate:** Market tab → segmented control (0.5 / 1 / 5 / 20 ticks per stock per second). 20/s is 200 ticks/s across the 10 stocks. The default rate is the constant `kDefaultTickRate` in `lib/data/market/mock_market_feed.dart`.
- **Order history:** Holdings tab → receipt icon.
- **Reset demo data:** Holdings tab → ⋮ menu. Clears wallet, holdings and orders. Watchlists are kept.

## Architecture

State management is [Riverpod](https://riverpod.dev). The code is layered so that business rules do not depend on Flutter widgets.

```
lib/
  main.dart                      app entry, injects SharedPreferences
  app/                           app shell, navigation, provider wiring
  core/                          money formatting/helpers, theme
  domain/                        pure Dart rules and models (no Flutter widgets, no I/O)
    models/                      Stock, Quote, Holding, Order, Portfolio, Watchlist
    order_validation.dart        quantity / balance / holdings checks
  data/                          feed and persistence
    market/                      MarketFeed interface + MockMarketFeed
    portfolio_repository.dart    saves wallet + holdings + orders
    watchlist_repository.dart    saves watchlists
    stock_catalog.dart           the 10 stocks and base prices
  features/                      one folder per screen/feature
    watchlist/  market/  ticket/  holdings/  orders/  portfolio/
  shared/widgets/                QuoteTile (flashing price row), InfoRow
test/                            unit tests for money, validation, portfolio, holdings, watchlists
```

## Key design decisions

### 1. The mock market feed
`MockMarketFeed` is the only source of prices; every screen reads from it.

- It simulates a random walk with mild mean reversion, in **integer paise** at the real **₹0.05 tick size**, with ±10% circuit limits around the previous close. Prices are converted to `Decimal` only when published.
- A 20 ms frame timer works out how many ticks are due from the elapsed time and the tick rate, so **any rate works** and a slow frame does not lose or bunch up ticks. A cap protects against a large backlog after the app was in the background.
- Ticks are **coalesced per frame**: each symbol is published at most once per frame. UI work is bounded by (symbols × frames), not by the tick rate.
- Each symbol exposes its own `ValueListenable<Quote>` that always holds the latest quote. A screen that is re-opened is therefore never stale.

### 2. Realtime UI under load
- A row listens only to **its own symbol**, so a tick rebuilds that row only.
- The flash is a separate `AnimationController` that repaints a background layer. The text subtree is passed as `child` and is not rebuilt per animation frame. Rows sit in `RepaintBoundary`, and prices use tabular figures so digits don't jitter.
- **Watchlist:** rows are keyed by symbol and read from the shared feed. After a reorder each row is still bound to its own stock, and the same stock in two watchlists shows identical prices.
- **Holdings:** ticks re-sort an internal list, but the list calls `setState` **only when the order actually changes** (for example a row crossing from loss to profit). Between reorders, each row updates itself.

### 3. Money handling
- All money is `Decimal` (`package:decimal`). `double` is not used for money.
- A holding stores its **exact amount invested** rather than a rounded average price. Average cost is derived for display. When shares are sold, the removed cost is rounded to the paisa. As a result, the **summary always equals the sum of the rows** and nothing drifts.
- Order value = quantity × the LTP **at the moment of submission**. Validation and execution happen with no `await` in between, so a double-tap can't pass a check against stale state.
- Money is formatted with Indian digit grouping (₹12,34,567.50).

### 4. Persistence
- Wallet, holdings and orders are saved together as **one JSON write** (`shared_preferences`), so a crash can never leave a deducted balance without its holding. Watchlists are saved the same way.
- Prices are stored as strings, not floats. Corrupt or incompatible saved data falls back to a clean default instead of crashing at launch. Unknown symbols in saved watchlists are dropped.

## Validation and edge cases
- Quantity: empty, zero, negative, fractional (`1.5`, `2.0`) and non-numeric input is rejected with an inline message. There is a per-order maximum.
- Buy is blocked when the order value exceeds the wallet balance. This is re-checked on every tick while the ticket is open, and again at submit.
- Sell is blocked when it exceeds the held quantity, or when nothing is held. Selling the full quantity removes the holding.
- Watchlists: duplicate or empty names are rejected (case-insensitive), the last watchlist can be deleted (a clear empty state is shown), and a stock can't be added twice to one list.
- If saving fails, the order is rolled back and the user sees an error.

## Tests
`flutter test` covers: decimal formatting and percent maths; order validation (including exact decimal cases); buy/sell/average-cost behaviour; persistence across a simulated restart; holdings sorting and summary-equals-sum-of-rows; and watchlist create/rename/delete, reorder semantics, undo and persistence.

## Assumptions and limitations
- Market orders only, no brokerage or fees, no market hours. The wallet is cash only, so "margin" means available balance.
- Prices are simulated and not related to real quotes. Starting prices are reasonable placeholders.
- Storage uses `shared_preferences` for simplicity. A database would be the next step for very large order histories.
