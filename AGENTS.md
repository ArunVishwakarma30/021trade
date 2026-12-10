# Project Context for AI Agents

Read this file before starting work. **After every feature implementation or change, update it**: the status table, the changelog and, if they changed, the structure and conventions.

## Overview
- Flutter app (Flutter 3.41.9, Dart 3.11.5) following Clean Architecture.
- Packages: flutter_bloc, equatable, get_it, go_router, sqflite, path_provider, path, intl, logger, flutter_screenutil.

## Structure
```
lib/
  main.dart                         # initDependencies(); MyApp(marketDataService, watchlistRepository, portfolio) = MultiRepositoryProvider(AppRouteObserver, PortfolioUnitOfWork); router observers: [AppRouteObserver, NavigationLogger] + MultiBlocProvider(MarketCubit eager, WatchlistsCubit..load()) + MaterialApp.router
  core/
    database/database_helper.dart   # Singleton; app_database.db v4; foreign_keys ON; static onConfigure/onCreate/onUpgrade (public for tests)
    di/injection_container.dart     # get_it `sl`; registers DatabaseHelper, Database, MarketDataService, WatchlistRepository, PortfolioUnitOfWork
    router/app_router.dart          # createAppRouter(observers:) (go_router); typedef AppRouteObserver = RouteObserver<ModalRoute<void>>; AppRoutes: '/' watchlists, '/watchlists/:id' detail, '/market' overview, '/trade/:symbol' ticket, '/order-confirmation' (extra: OrderReceipt), '/portfolio'
    router/navigation_logger.dart   # NavigationLogger (NavigatorObserver): logs PUSH/POP/REPLACE/REMOVE/GESTURE with previous -> new page (name/path pattern + params)
    utils/app_logger.dart           # global `appLogger` (logger pkg)
    utils/price_formatter.dart      # PriceFormatter.price/change/percent for paise -> "₹2,950.00", "+12.30", "+0.42%"
    theme/app_colors.dart           # AppColors palette (midnight navy + teal + indigo; gain emerald / loss rose) + MarketColors ThemeExtension (forChange, flash)
    theme/app_theme.dart            # AppTheme.dark(): the only theme (dark), Inter font, tabular figures, component themes
    theme/app_page_transitions.dart # FadeSlidePageTransitionsBuilder (Android/desktop); Cupertino on iOS/macOS
    widgets/{stock_avatar,change_badge,empty_state,fade_in}.dart  # shared visual pieces
assets/fonts/inter/                 # Inter Regular/Medium/SemiBold/Bold (OFL, bundled: no runtime font fetch)
  features/
    market_data/
      domain/entities/stock.dart        # Stock(symbol, price, openPrice, change) — all int paise; dayChange/dayChangePercent getters
      domain/entities/price_tick.dart   # PriceTick(symbol, price, change, timestamp) emitted per tick
      data/datasources/initial_stocks.dart  # kInitialStockPrices: 10 NSE symbols -> initial paise
      data/services/market_data_service.dart # MarketDataService singleton (see below)
      presentation/cubit/market_cubit.dart   # MarketCubit: MarketState(Map<symbol, Stock>) refreshed on every tick; starts the service; ticksPerSecond / setTickRate()
      presentation/pages/market_overview_page.dart  # all 10 stocks; AppBar tick-rate menu (1..200/s); opened from the WatchlistsPage AppBar chart icon
      presentation/widgets/market_overview_row.dart # stateful row: own-symbol distinct subscription + green/red flash AnimationController
    portfolio/
      domain/entities/portfolio_position.dart      # PortfolioPosition(holding, ltp): invested/currentValue/pnl/pnlPercent; PortfolioSummary.of(positions)
      presentation/cubit/portfolio_cubit.dart (+ portfolio_state.dart)  # holdings via PortfolioUnitOfWork.holdings + live prices from MarketCubit; PortfolioSort {pnl, value, symbol}
      presentation/pages/portfolio_page.dart       # summary card + rows; sort menu; row tap -> /trade/:symbol; RouteAware: reloads in didPopNext
      presentation/widgets/{holding_row,portfolio_summary_card,pnl_text}.dart  # BlocSelector-scoped so a tick rebuilds only what changed
    trade/
      domain/entities/order_side.dart              # enum OrderSide { buy, sell } with label
      domain/entities/holding.dart                 # Holding(symbol, quantity, avgCost paise/share)
      domain/entities/order.dart                   # OrderRequest, OrderReceipt, sealed OrderRejection (InsufficientFunds/InsufficientHoldings/InvalidOrder)
      domain/entities/order_record.dart            # stored order-history row
      domain/repositories/{wallet,holdings,order_history}_repository.dart, portfolio_unit_of_work.dart  # run((PortfolioTransaction tx) => ...) = one atomic transaction (tx.wallet/holdings/orders)
      domain/usecases/place_order.dart             # PlaceOrder: ALL buy/sell rules; static validate() shared with the ticket's live check
      data/repositories/portfolio_repositories_impl.dart  # Wallet/Holdings impls over a DatabaseExecutor + PortfolioUnitOfWorkImpl(.withDatabase for tests)
      presentation/cubit/trade_cubit.dart (+ trade_state.dart)  # per-ticket: load balance/held qty, submit -> receipt or inline error
      presentation/pages/trade_ticket_page.dart    # form (fields unchanged since the UI phase); creates its own TradeCubit; on receipt -> pushReplacement(confirmation)
      presentation/pages/order_confirmation_page.dart  # receipt summary; Done pops (or go('/'))
      presentation/widgets/info_row.dart           # label/value row that scales long values down
    watchlist/
      domain/entities/watchlist.dart         # Watchlist(int id, name, symbols): unique symbols, ordered; id = DB row id
      domain/repositories/watchlist_repository.dart   # abstract WatchlistRepository
      data/repositories/watchlist_repository_impl.dart # sqflite impl via DatabaseHelper; .withDatabase(db) for tests
      presentation/cubit/watchlists_cubit.dart (+ watchlists_state.dart)  # load() + CRUD + add/remove/move; persists via repository
      presentation/pages/watchlists_page.dart       # list; create/rename (name dialog, unique case-insensitive), delete (confirm)
      presentation/pages/watchlist_detail_page.dart # ReorderableListView (ValueKey(symbol)), swipe-to-remove + Undo, add via picker; row tap -> /trade/:symbol
      presentation/widgets/stock_row.dart           # BlocSelector on MarketCubit -> rebuilds only on its own symbol's tick
      presentation/widgets/{stock_picker_dialog,watchlist_name_dialog}.dart
test/
  features/market_data/market_data_service_test.dart
  features/watchlist/watchlists_cubit_test.dart           # against in-memory SQLite, incl. simulated restart
  features/watchlist/watchlist_repository_impl_test.dart  # SQL behaviour, FK, v1->v2 upgrade
  features/market_data/market_overview_page_test.dart  # rows, flash colour/fade, tick-rate menu at 50/s
  features/trade/trade_ticket_page_test.dart  # form, buy -> confirmation -> Done, inline errors, sell-all
  features/trade/place_order_test.dart        # order rules on real SQLite: avg cost, rollback, concurrency, CHECKs, v2->v3 upgrade
  features/portfolio/portfolio_cubit_test.dart  # maths, sorting, throttled resort, ignores unheld ticks (fakeAsync)
  features/portfolio/portfolio_page_test.dart   # empty state, live summary, sort menu, sell from portfolio -> refreshed on return
  helpers/in_memory_portfolio.dart            # fake PortfolioUnitOfWork for widget tests (rolls back on throw)
  core/navigation_logger_test.dart  # push/pushNamed/replace/remove/pop/dialog + go_router names & params
  helpers/test_database.dart        # openTestDatabase(): in-memory sqflite_common_ffi DB with the app schema
  helpers/in_memory_watchlist_repository.dart  # fake repo for widget tests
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

## Database Schema (v4)
- `watchlists(id INTEGER PK, name TEXT NOT NULL)`
- `watchlist_stocks(id INTEGER PK, watchlist_id INTEGER NOT NULL FK->watchlists ON DELETE CASCADE, symbol TEXT NOT NULL, position INTEGER NOT NULL, UNIQUE(watchlist_id, symbol))` plus an index on (watchlist_id, position)
- Positions are 0-based and contiguous. addStock shifts later rows down, removeStock closes the gap, reorderStocks rewrites all of them.
- `wallet(id INTEGER PK, balance INTEGER NOT NULL CHECK >= 0)`: a single row `id = DatabaseHelper.walletId` (1), seeded with `initialWalletBalance` (₹1,00,000 = 10000000 paise)
- `holdings(symbol TEXT PK, quantity INTEGER NOT NULL CHECK > 0, avg_cost INTEGER NOT NULL CHECK >= 0)`: a row exists only while quantity > 0
- `orders(id PK, side TEXT CHECK in (buy,sell), symbol, quantity >0, price >0, value, balance_after >=0, executed_at INTEGER utc-ms)`: append-only order history, written in the same transaction as wallet + holdings
- Migrations: bump `DatabaseHelper.databaseVersion` and add a guarded step in `onUpgrade` (`if (oldVersion < N && newVersion >= N)`). Make `onCreate` produce the same final schema.

## Watchlist Persistence Model
- `WatchlistsCubit` starts with `isLoading: true`. `load()` is called on creation in `main.dart`, and WatchlistsPage shows a spinner until it finishes.
- Edits are optimistic: state is emitted first, then the write runs through a serial queue in call order. If a write fails, the error is logged and the cubit reloads from the DB. `create()` waits for the DB to get the id.

## Market Overview Performance Notes
- Each row subscribes to `MarketCubit.stream.map(s[symbol]).distinct()`, so a tick rebuilds only that row.
- The flash is an `AnimatedBuilder` that recolours a `ColoredBox` inside a `RepaintBoundary`. The row's text isn't rebuilt during the fade.
- Rows have a fixed height (64). The flash restarts from full on each new tick for that symbol.
- Change/% are measured from the open, the same as in watchlists. Flash direction comes from the last tick.
- The tick rate is global: changing it affects every screen. Default is 5/s.

## Order Execution Rules (PlaceOrder)
- Everything is integer paise. `value = quantity * price`, where price is the LTP when Submit is tapped.
- Buy: reject with `InsufficientFunds` if balance < value. Otherwise balance -= value and the holding is upserted with `newAvg = roundHalfUp((heldQty*avg + value) / newQty)`.
- Sell: reject with `InsufficientHoldings` if held < qty. Otherwise balance += value, qty is reduced (avg cost unchanged), and the row is deleted at 0.
- All reads and writes for an order run in one `PortfolioUnitOfWork.run` transaction. Any throw rolls everything back, and concurrent orders can't overspend.
- The ticket runs `PlaceOrder.validate` live (on every keystroke, side change and LTP tick) and disables Submit while it fails. The message shows as the quantity field's errorText (e.g. "Insufficient balance: order value ₹4,100.00, available ₹1,000.00", "You only hold 3 shares"). The transaction re-validates with the stored values, so a race still can't overspend.
- Every executed order is recorded in `orders` inside the same transaction. There's no order-history UI yet (not required); read with `PortfolioUnitOfWork.orders.getOrders()` (newest first).

## Portfolio Notes
- P&L = qty*LTP - qty*avgCost, all in paise. A % is a double for display only. With no quote, value = invested.
- Default sort is P&L (desc). Value is also desc, Symbol is asc, and ties break by symbol.
- With P&L or Value sorting, rows are re-sorted at most once per `resortInterval` (1s), so they don't jump on every tick. Values update every tick.
- The list rebuilds only when `order` changes (compare with `listEquals`: lists are re-wrapped on every copyWith, so `!=` is always true). Rows and the summary use BlocSelector.
- Refresh after trading: `PortfolioPage` is `RouteAware` on the app's `AppRouteObserver` (created in `MyApp`, passed to `createAppRouter(observers:)`, provided via RepositoryProvider) and reloads in `didPopNext`. Awaiting `context.push` doesn't work because the ticket gets `pushReplacement`d by the confirmation and that future never completes.
- Entry point: the 'Holdings' wallet icon on the WatchlistsPage AppBar.

## Testing & Performance
- `flutter test` runs unit and widget tests (62). `test/performance/rebuild_scope_test.dart` asserts that at 50 ticks/sec each tick rebuilds only its own row on Market Overview, Watchlist detail and Portfolio, and that list containers don't rebuild (Portfolio: at most ~1 resort/s). It hooks `debugOnRebuildDirtyWidget` and counts only rebuild roots (the row widget, or the BlocSelector inside it), because the hook also fires for every descendant updated.
- Profile frame timings: `flutter drive --profile -d macos --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart` (results in build/integration_response_data.json). It covers Market Overview, Watchlist (10) and Portfolio (10) at 50 and 200 tps. macOS needs `com.apple.security.network.client` in DebugProfile.entitlements (added) for watchPerformance. **Not yet completed:** the user stopped the run, so no frame-timing numbers are recorded yet.
- Test gotchas: in `testWidgets`, don't `await` a StreamSubscription.cancel() (it leaves the fake-async zone and the next pump hangs). Stop the feed before assertions that may fail. A failing test with the periodic feed running hangs the binding.

## Navigation Logging
- Every navigation event is logged via `appLogger` (debug builds only), e.g. `PUSH     watchlists/:id {id: 1}  →  trade/:symbol {symbol: TCS}`.
- Page label = `RouteSettings.name` (go_router: route `name`, else path pattern) + arguments (go_router: path + query params). Unnamed routes (dialogs, menus) show their type, e.g. `DialogRoute<String>`.
- go_router's `context.pushReplacement` logs as PUSH (new) + REMOVE (old), not REPLACE. `didRemove`'s second route is the one *below* the removed route (may be none).

## Assignment Requirements Coverage
The full assignment spec is in the conversation history. Every listed requirement is implemented; scenarios map to tests:
- Watchlist: restore after restart (watchlists_cubit_test), reorder keeps price binding + two lists identical (requirement_scenarios_test), remove persists (cubit tests), empty state + tap opens ticket (widget_test, trade_ticket_page_test).
- Live prices: only affected rows rebuild at 50 tps (performance/rebuild_scope_test), up/down flash colours (market_overview_page_test), current prices on return (requirement_scenarios_test).
- Ticket: live LTP/value, blocked over-balance buy and over-held sell, digits-only qty with >0, exact paise maths, order recorded (trade_ticket_page_test, place_order_test, trade_cubit_test).
- Holdings: buy creates/updates, sell-to-zero removes (place_order_test, portfolio_page_test), P&L sort resorts as prices move (portfolio_cubit_test), summary == sum of rows (requirement_scenarios_test), 10 holdings rebuild scope (rebuild_scope_test).

## UI / Theme
- Dark mode only (`themeMode: ThemeMode.dark`). Three shades: midnight navy surfaces, teal primary, indigo secondary. Gain/loss colours come from `MarketColors.of(context)`; never hard-code `Colors.green/red`.
- Font: bundled Inter, tabular figures on by default in the text theme, so ticking prices don't change width.
- Animations are one-shot or tick-driven only (FadeIn entrance, confirmation check pop, page transitions, row flash). Nothing loops, so `pumpAndSettle` still works where it did before.
- `StockAvatar` draws its letter as `RichText` inside `ExcludeSemantics`: it's decorative, and a plain `Text('W')` would collide with `find.text(...)` for short names in tests.
- The market row's flash `ColoredBox` must stay the first `ColoredBox` in the row (market_overview_page_test reads it). Ticket screen shows LTP, order value and wallet balance once each (tests expect `findsOneWidget`).
- Visual changes must not touch cubits, use cases, repositories, routes or any text/tooltip/key that tests look up.

## Conventions
- Each feature lives in `lib/features/<feature>/` with `data/`, `domain/` and `presentation/` layers.
- Register dependencies in `lib/core/di/injection_container.dart`.
- Create new tables in `DatabaseHelper._onCreate`. For schema changes, bump `_databaseVersion` and add `onUpgrade`.
- State management uses flutter_bloc, navigation uses go_router.
- Run `flutter analyze` and `flutter test` before finishing.
- Store money as integer paise, never as double. Format with `PriceFormatter`.
- Rows in reorderable lists need a stable `ValueKey` on the top-level item widget.
- Widget tests: the market feed is a periodic timer. Inject a test service and `stop()` it before the test ends.
- Tests import `fake_async` directly (dev dependency).
- Widget tests on screens with live flashes: don't `pumpAndSettle` while ticks run (it never settles). Pump fixed durations instead.
- Widget tests can't do real sqflite I/O inside fakeAsync. Use `InMemoryWatchlistRepository` there, and the ffi test DB for unit tests.
- Repositories: abstract class in `domain/repositories`, implementation in `data/repositories`, registered in get_it.

## Feature Status
| Feature | Status | Notes |
|---------|--------|-------|
| Project setup (deps, core/, DI, DB helper) | Done | No feature UI or logic yet |
| Market data engine | Done | Service + models + MarketCubit; prices not persisted |
| Watchlists UI | Done | Row tap opens the trade ticket |
| Watchlists persistence (SQLite) | Done | Repository + cubit wiring; DB v2 |
| Trade ticket UI | Done | |
| Order execution + wallet/holdings/order-history persistence | Done | Market orders at LTP; live inline validation; no history UI |
| Portfolio (holdings) view | Done | Opened from the Holdings icon on the home AppBar |
| Market overview | Done | Flash on tick, tick-rate control; not profiled on a real device yet |
| UI polish (dark theme, Inter, transitions) | Done | Visual only; no logic or flow changes |

## Next Up
- The ticket doesn't show the held quantity (TradeState.heldQuantity is loaded but not displayed).
- No order-history screen (data is recorded). No add-funds flow.
- Profile frame-timing run (integration_test/perf_test.dart) not completed yet.
- Market overview rows don't open the ticket yet; only watchlist rows do.
- No user-facing error when a DB write fails: the cubit only logs and reloads.
- flutter_screenutil is not wired yet (no `ScreenUtilInit`).
- No custom launcher icon / splash yet (platform default icons).

## Changelog
- 2026-12-09: Initial setup: added dependencies, Clean Architecture folders, DatabaseHelper singleton, get_it DI.
- 2026-12-09: Market data engine: Stock/PriceTick entities, 10 hardcoded stocks, MarketDataService singleton with a broadcast tick stream and configurable rate, unit tests.
- 2026-12-09: Watchlists UI: multiple in-memory watchlists (create/rename/delete), detail page with live prices, picker to add stocks, drag reorder, swipe remove with undo. Added go_router, MarketCubit, PriceFormatter and appLogger. Replaced the demo counter app and its test.
- 2026-12-09: Watchlist persistence: DB v2 schema (with v1 upgrade), WatchlistRepository + sqflite impl, cubit loads on start and persists every edit; watchlist ids are now int; dev dep sqflite_common_ffi for tests.
- 2026-12-09: Market overview page (`/market`): live rows with up/down flash, tick-rate menu; MarketCubit gained ticksPerSecond/setTickRate; chart icon on WatchlistsPage AppBar.
- 2026-12-09: Trade ticket UI (`/trade/:symbol`): side selector, quantity validation, live LTP and order value, placeholder wallet, submit logs only. Watchlist row tap now opens it.
- 2026-12-09: Order execution: DB v3 (wallet + holdings), Wallet/Holdings repositories + PortfolioUnitOfWork, PlaceOrder use case, TradeCubit, inline errors on the ticket, OrderConfirmationPage. onUpgrade now respects newVersion.
- 2026-12-10: Portfolio view (`/portfolio`): live positions, summary, P&L/value/symbol sort with throttled resort, tap -> trade, reload on return. No entry button yet.
- 2026-12-10: Tests & polish: unit tests for PriceFormatter, MarketDataService (idempotent start, dispose, floor, shared state), MarketCubit, TradeCubit; rebuild-scope perf test; profile integration perf test (+ macOS network.client entitlement for debug/profile). Fixes: DatabaseHelper concurrent-open race (cache the Future), "-0.00%" display. fake_async/integration_test/flutter_driver dev deps.
- 2026-12-10: Route observer: AppRouteObserver registered on GoRouter; PortfolioPage uses RouteAware.didPopNext instead of a routerDelegate listener.
- 2026-12-10: NavigationLogger observer registered on the router: logs push/pop/replace/remove/back-gesture with previous and new page.
- 2026-12-10: Requirements pass: order history (DB v4 `orders`, recorded atomically), PortfolioTransaction for run(), PlaceOrder.validate shared with the ticket's live inline validation (Submit disabled), Holdings entry icon on home, requirement_scenarios_test.
- 2026-12-10: UI polish: dark theme (navy/teal/indigo), bundled Inter font, card layouts with stock avatars and gain/loss badges, empty-state illustrations, fade/slide page transitions, one-shot entrance animations, styled dialogs/ticket/confirmation/portfolio summary. MaterialApp title is now '021 Trade'. No logic, routing or test changes.
- 2026-12-10: Code comments: doc/why-comments added where intent wasn't obvious (main/DI/router wiring, SQLite repositories, TradeCubit, page behaviours). Comments only; no code changes.
- 2026-12-10: App display name set to "021 Trade" on all platforms (Android label, iOS CFBundleDisplayName/CFBundleName, macOS PRODUCT_NAME, web title/manifest, Windows/Linux window titles). Package name and bundle IDs unchanged.
- 2026-12-10: README rewritten: demo video + release APK links (Google Drive), features, run/build/test instructions, architecture and design decisions.
