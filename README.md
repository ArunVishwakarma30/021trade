# 021 Trade

A simulated stock-trading app built with Flutter. It has live prices, watchlists, buy and sell orders, and a portfolio with live profit and loss. A mock market feed generates the prices, and everything is saved on the device in SQLite.

## Demo and download

| | Link |
|---|---|
| **Screen recording of every feature (.mp4)** | [Watch on Google Drive](https://drive.google.com/file/d/1PcJ746EaF7qIabxez_q8JhHZ9Ouz6Q0N/view?usp=sharing) |
| **Release APK for Android** | [Download from Google Drive](https://drive.google.com/file/d/1FH8BZgrFPyDPfM6cIjcuWW-rbZyHFnBk/view?usp=sharing) |

**Installing the APK:** download it on an Android phone, open it, and allow installing from unknown sources when Android asks.

---

## Features

**1. Watchlists**
- Create, rename and delete several watchlists. Names must be unique, ignoring case.
- Add stocks from a picker that lists the 10 available NSE stocks.
- Drag to reorder. Swipe to remove, with Undo.
- Each row shows the symbol, last price, change and change %, updating live.
- Watchlists and their stocks are kept when the app restarts.
- Tap a row to open the Buy/Sell ticket for that stock.

**2. Live market (mock feed)**
- One feed supplies prices to the whole app.
- Rows flash green when a price goes up and red when it goes down.
- The tick rate can be changed in the app, from 1 to 200 ticks per second.
- When a price changes, only that stock's row is redrawn. A test checks this at 50 ticks per second.

**3. Buy/Sell ticket**
- Choose Buy or Sell and enter a quantity. The live price and order value update as you type.
- Mistakes show up as you type: not enough balance, selling more than you hold, or a zero or invalid quantity. Submit stays disabled until the order is valid.
- The order fills at the live price at the moment you submit. A confirmation screen follows.
- The wallet balance (starting at ₹1,00,000) and the order history are kept when the app restarts.

**4. Holdings**
- Each holding shows quantity, average cost, last price, current value, and profit or loss in ₹ and %, all updating live.
- Sort by P&L (the default, highest first), by current value or by symbol.
- A summary at the top shows total invested, current value and total profit or loss.
- Selling all of a stock removes it. Tap a row to trade that stock.

---

## How to run

### Requirements
- **Flutter 3.41.x** (Dart 3.11.x). Check with `flutter --version`.
- One of:
  - an Android emulator or phone
  - an iOS Simulator or iPhone (needs Xcode)
  - macOS, as a desktop app
- **Web isn't supported**, because the app uses SQLite through `sqflite`, which doesn't run in the browser.

### Steps
```bash
# 1. Clone the repository
git clone https://github.com/ArunVishwakarma30/021trade.git
cd 021trade

# 2. Install dependencies
flutter pub get

# 3. List the available devices and start the app
flutter devices
flutter run                # debug build
flutter run --release      # smooth build; use this to judge live-price performance
```

> Debug builds can stutter at high tick rates. Use `--release` on a phone or emulator, or `--profile` on the iOS Simulator, to judge smoothness.

### Build a release APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Run the tests
```bash
flutter analyze
flutter test        # 72 unit and widget tests
```

The tests cover:
- the order rules, run against a real in-memory SQLite database
- saving and restoring data across a restart, including database upgrades
- each requirement scenario from the brief
- a performance test that checks how much of the screen is redrawn on each price change

---

## Architecture

Clean Architecture, with one folder per feature:

```
lib/
  core/        database, dependency setup (get_it), router (go_router), theme, shared widgets, utilities
  features/
    market_data/   mock price feed (MarketDataService) + Market screen
    watchlist/     watchlists, saved in SQLite
    trade/         Buy/Sell ticket, order rules (PlaceOrder), wallet, holdings and order-history storage
    portfolio/     Holdings screen with live profit and loss
```

Each feature is split into `domain/` (entities, repository interfaces, use cases), `data/` (SQLite implementations) and `presentation/` (cubits, pages, widgets).

**Packages:**
- flutter_bloc (state management)
- go_router (navigation)
- get_it (dependency setup)
- sqflite (local database)
- intl (formatting ₹ amounts)
- equatable, logger

## Design decisions
- **Money is stored as whole paise, never decimals.** Prices, balances and averages are integers, so there's no floating-point rounding drift. The average cost is rounded half-up. Percentages are the only decimals, and they're only used for display.
- **One price feed.** `MarketDataService` holds the latest price for each stock and broadcasts each price change. Every screen reads prices through a single `MarketCubit`, so the same stock always shows the same price everywhere.
- **Redrawing only what changed.** Each row listens to its own stock's price. The row flash is an animation in its own drawing layer. Holdings re-sort at most once a second, so rows don't jump on every tick.
- **Orders are all-or-nothing.** The balance check, the wallet update, the holding update and the order-history entry all happen in one database transaction. If any step fails, nothing changes, and two orders can't overspend together.
- **Instant edits.** Watchlist changes appear on screen immediately and are saved in the background in order. If a save fails, the list reloads from the database.

## Known limitations
- Prices are simulated and aren't saved; the feed restarts from the starting prices each time the app opens.
- There's no screen to view order history (orders are saved) and no way to add funds.
- Only market orders are supported.
