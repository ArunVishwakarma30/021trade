import 'package:flutter/widgets.dart';

import '../utils/app_logger.dart';

/// Logs every navigation event with the previous and the new page.
///
/// Example output (buying from a watchlist):
///   PUSH     /  →  watchlists/:id {id: 1}
///   PUSH     watchlists/:id {id: 1}  →  trade/:symbol {symbol: TCS}
///   PUSH     trade/:symbol {symbol: TCS}  →  order-confirmation
///   REMOVE   trade/:symbol {symbol: TCS}  (below: watchlists/:id {id: 1})
///   POP      order-confirmation  →  watchlists/:id {id: 1}
///
/// go_router navigates with the pages API, so `context.pushReplacement`
/// appears as a PUSH of the new page plus a REMOVE of the old one; REPLACE is
/// only logged for imperative `Navigator.pushReplacement*` calls.
/// `context.pushNamed`/`goNamed` log the same as their path-based versions.
///
/// go_router names each page after its route `name` or, if unnamed, its path
/// pattern, and passes path + query parameters as arguments, which are shown
/// in braces. Dialogs, menus and bottom sheets are routes too; they have no
/// name, so their route type is shown instead (e.g. `DialogRoute<String>`).
///
/// Logs go through [appLogger], whose default filter prints in debug builds
/// only.
class NavigationLogger extends NavigatorObserver {
  NavigationLogger({void Function(String message)? log})
    : _log = log ?? appLogger.i;

  final void Function(String message) _log;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log('PUSH     ${describe(previousRoute)}  →  ${describe(route)}');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log('POP      ${describe(route)}  →  ${describe(previousRoute)}');

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _log('REPLACE  ${describe(oldRoute)}  →  ${describe(newRoute)}');

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log('REMOVE   ${describe(route)}  (below: ${describe(previousRoute)})');

  @override
  void didStartUserGesture(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) => _log(
    'GESTURE  back swipe started on ${describe(route)}  →  '
    '${describe(previousRoute)}',
  );

  /// Human-readable page label: name (or route type) plus non-empty arguments.
  static String describe(Route<dynamic>? route) {
    if (route == null) return '(none)';
    final name = route.settings.name ?? route.runtimeType.toString();
    final args = route.settings.arguments;
    final hasArgs = args != null && !(args is Map && args.isEmpty);
    return hasArgs ? '$name $args' : name;
  }
}
