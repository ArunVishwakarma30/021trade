# Project Context for AI Agents

Read this file before starting work. **After every feature implementation or change, update it**: the status table, the changelog and, if they changed, the structure and conventions.

## Overview
- Flutter app (Flutter 3.41.9, Dart 3.11.5) following Clean Architecture.
- Packages: flutter_bloc, equatable, get_it, go_router, sqflite, path_provider, path, intl, logger, flutter_screenutil.

## Structure
```
lib/
  main.dart                         # initDependencies(); MyApp(marketDataService) = MultiBlocProvider(MarketCubit eager, WatchlistsCubit) + MaterialApp.router
  core/
    database/database_helper.dart   # Singleton DatabaseHelper; opens app_database.db (v1) via path_provider; onCreate empty, no tables yet
    di/injection_container.dart     # get_it `sl`; registers DatabaseHelper, Database, MarketDataService
    router/app_router.dart          # createAppRouter() (go_router); AppRoutes: '/' watchlists, '/watchlists/:id' detail
    utils/app_logger.dart           # global `appLogger` (logger pkg)
    utils/price_formatter.dart      # PriceFormatter.price/change/percent for paise -> "₹2,950.00", "+12.30", "+0.42%"
  features/
    market_data/
      domain/entities/stock.dart        # Stock(symbol, price, openPrice, change) — all int paise; dayChange/dayChangePercent getters
      domain/entities/price_tick.dart   # PriceTick(symbol, price, change, timestamp) emitted per tick
      data/datasources/initial_stocks.dart  # kInitialStockPrices: 10 NSE symbols -> initial paise
      data/services/market_data_service.dart # MarketDataService singleton (see below)
      presentation/cubit/market_cubit.dart   # MarketCubit: MarketState(Map<symbol, Stock>) refreshed on every tick; starts the service
    watchlist/
      domain/entities/watchlist.dart         # Watchlist(id, name, symbols) — unique symbols, ordered
      presentation/cubit/watchlists_cubit.dart (+ watchlists_state.dart)  # in-memory CRUD + add/remove/move symbols
      presentation/pages/watchlists_page.dart       # list; create/rename (name dialog, unique case-insensitive), delete (confirm)
      presentation/pages/watchlist_detail_page.dart # ReorderableListView (ValueKey(symbol)), swipe-to-remove + Undo, add via picker
      presentation/widgets/stock_row.dart           # BlocSelector on MarketCubit -> rebuilds only on its own symbol's tick
      presentation/widgets/{stock_picker_dialog,watchlist_name_dialog}.dart
test/
  features/market_data/market_data_service_test.dart
  features/watchlist/watchlists_cubit_test.dart
  widget_test.dart                  # end-to-end app flow (create list, add stock, live price, drag reorder, swipe remove)
```

## Market Data Engine (MarketDataService)
- Singleton: `MarketDataService.instance` / `MarketDataService()`. `MarketDataService.test(random:, ticksPerSecond:)` makes isolated instances for tests only.
- Single source of truth: holds the latest `Stock` for every symbol; read with `stocks`, `stockFor(symbol)`, `symbols`.
- `ticks` is a broadcast `Stream<PriceTick>`, so every listener gets identical ticks.
- `start()` / `stop()` / `dispose()`. Not started automatically, so call `start()` when the UI needs prices.
- `ticksPerSecond` (default 5) can be changed at runtime and restarts the timer if it's running.
- Each tick picks ONE random stock and applies a non-zero random delta of at most 0.1% of its price (`maxDeltaBasisPoints` = 10, minimum 1 paise). Price never drops below 1 paise.
- Registered in get_it. UI reads prices through `MarketCubit`, which `main.dart` creates eagerly (`lazy: false`) so the feed starts at launch.
- `MyApp` takes the service as a constructor arg so tests can inject `MarketDataService.test()`. Stop it at the end of the test body.

## Conventions
- Each feature lives in `lib/features/<feature>/` with `data/`, `domain/` and `presentation/` layers.
- Register dependencies in `lib/core/di/injection_container.dart`.
- Create new tables in `DatabaseHelper._onCreate`. For schema changes, bump `_databaseVersion` and add `onUpgrade`.
- State management uses flutter_bloc, navigation uses go_router.
- Run `flutter analyze` and `flutter test` before finishing.
- Store money as integer paise, never as double. Format with `PriceFormatter`.
- Rows in reorderable lists need a stable `ValueKey` on the top-level item widget.
- Widget tests: the market feed is a periodic timer. Inject a test service and `stop()` it before the test ends.

## Feature Status
| Feature | Status | Notes |
|---------|--------|-------|
| Project setup (deps, core/, DI, DB helper) | Done | No feature UI or logic yet |
| Market data engine | Done | Service + models + MarketCubit; prices not persisted |
| Watchlists UI | Done | In-memory only (lost on restart); row tap only logs the symbol |

## Next Up
- Trade page: `WatchlistDetailPage._openTrade(symbol)` currently only logs. Add a route in `app_router.dart` and navigate from there.
- Persist watchlists in SQLite: add tables in `DatabaseHelper._onCreate` and a repository behind `WatchlistsCubit`.
- flutter_screenutil is not wired yet (no `ScreenUtilInit`).

## Changelog
- 2026-12-09: Initial setup: added dependencies, Clean Architecture folders, DatabaseHelper singleton, get_it DI.
- 2026-12-09: Market data engine: Stock/PriceTick entities, 10 hardcoded stocks, MarketDataService singleton with a broadcast tick stream and configurable rate, unit tests.
- 2026-12-09: Watchlists UI: multiple in-memory watchlists (create/rename/delete), detail page with live prices, picker to add stocks, drag reorder, swipe remove with undo. Added go_router, MarketCubit, PriceFormatter and appLogger. Replaced the demo counter app and its test.
