# Project Context for AI Agents

Read this file before starting work. **After every feature implementation or change, update it**: the status table, the changelog and, if they changed, the structure and conventions.

## Overview
- Flutter app (Flutter 3.41.9, Dart 3.11.5) following Clean Architecture.
- Packages: flutter_bloc, equatable, get_it, go_router, sqflite, path_provider, path, intl, logger, flutter_screenutil.

## Structure
```
lib/
  main.dart                         # awaits initDependencies() before runApp (demo counter UI still in place)
  core/
    database/database_helper.dart   # Singleton DatabaseHelper; opens app_database.db (v1) via path_provider; onCreate empty, no tables yet
    di/injection_container.dart     # get_it `sl`; initDependencies() registers DatabaseHelper and Database
  features/
    market_data/
      domain/entities/stock.dart        # Stock(symbol, price, openPrice, change) — all int paise; dayChange/dayChangePercent getters
      domain/entities/price_tick.dart   # PriceTick(symbol, price, change, timestamp) emitted per tick
      data/datasources/initial_stocks.dart  # kInitialStockPrices: 10 NSE symbols -> initial paise
      data/services/market_data_service.dart # MarketDataService singleton (see below)
test/
  features/market_data/market_data_service_test.dart
```

## Market Data Engine (MarketDataService)
- Singleton: `MarketDataService.instance` / `MarketDataService()`. `MarketDataService.test(random:, ticksPerSecond:)` makes isolated instances for tests only.
- Single source of truth: holds the latest `Stock` for every symbol; read with `stocks`, `stockFor(symbol)`, `symbols`.
- `ticks` is a broadcast `Stream<PriceTick>`, so every listener gets identical ticks.
- `start()` / `stop()` / `dispose()`. Not started automatically, so call `start()` when the UI needs prices.
- `ticksPerSecond` (default 5) can be changed at runtime and restarts the timer if it's running.
- Each tick picks ONE random stock and applies a non-zero random delta of at most 0.1% of its price (`maxDeltaBasisPoints` = 10, minimum 1 paise). Price never drops below 1 paise.
- Not registered in get_it yet (the task said not to touch other files). Register it in `injection_container.dart` when a feature consumes it.

## Conventions
- Each feature lives in `lib/features/<feature>/` with `data/`, `domain/` and `presentation/` layers.
- Register dependencies in `lib/core/di/injection_container.dart`.
- Create new tables in `DatabaseHelper._onCreate`. For schema changes, bump `_databaseVersion` and add `onUpgrade`.
- State management uses flutter_bloc, navigation uses go_router.
- Run `flutter analyze` and `flutter test` before finishing.
- Store money as integer paise, never as double.

## Feature Status
| Feature | Status | Notes |
|---------|--------|-------|
| Project setup (deps, core/, DI, DB helper) | Done | No feature UI or logic yet |
| Market data engine | Done | Service + models + tests; no UI, not in DI, prices not persisted |

## Next Up
- Market data UI (watchlist) and bloc consuming `MarketDataService.ticks`.
- Register `MarketDataService` in get_it and call `start()` at app start or when a screen opens.
- Routing (go_router) and ScreenUtil are not wired into `MyApp` yet.

## Changelog
- 2026-12-09: Initial setup: added dependencies, Clean Architecture folders, DatabaseHelper singleton, get_it DI.
- 2026-12-09: Market data engine: Stock/PriceTick entities, 10 hardcoded stocks, MarketDataService singleton with a broadcast tick stream and configurable rate, unit tests.
