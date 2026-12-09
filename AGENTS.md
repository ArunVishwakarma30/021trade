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
  features/                         # one folder per feature (empty so far)
```

## Conventions
- Each feature lives in `lib/features/<feature>/` with `data/`, `domain/` and `presentation/` layers.
- Register dependencies in `lib/core/di/injection_container.dart`.
- Create new tables in `DatabaseHelper._onCreate`. For schema changes, bump `_databaseVersion` and add `onUpgrade`.
- State management uses flutter_bloc, navigation uses go_router.
- Run `flutter analyze` before finishing.

## Feature Status
| Feature | Status | Notes |
|---------|--------|-------|
| Project setup (deps, core/, DI, DB helper) | Done | No feature UI or logic yet |

## Next Up
- No features started yet. Routing (go_router) and ScreenUtil are not wired into `MyApp` yet.

## Changelog
- 2026-12-09: Initial setup: added dependencies, Clean Architecture folders, DatabaseHelper singleton, get_it DI.
