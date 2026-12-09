import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_app/core/router/navigation_logger.dart';

void main() {
  testWidgets('logs push, pushNamed, replace, remove, pop and dialogs', (
    tester,
  ) async {
    final logs = <String>[];
    final navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        navigatorObservers: [NavigationLogger(log: logs.add)],
        routes: {
          '/': (_) => const Text('home'),
          '/a': (_) => const Text('a'),
          '/b': (_) => const Text('b'),
        },
      ),
    );
    final nav = navKey.currentState!;
    expect(logs, ['PUSH     (none)  →  /']);
    logs.clear();

    nav.pushNamed('/a', arguments: {'id': 7});
    await tester.pumpAndSettle();
    nav.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'unnamed-page'),
        builder: (_) => const Text('c'),
      ),
    );
    await tester.pumpAndSettle();
    nav.pushReplacementNamed('/b');
    await tester.pumpAndSettle();
    showDialog<void>(
      context: navKey.currentContext!,
      builder: (_) => const Text('dialog'),
    );
    await tester.pumpAndSettle();
    nav.pop();
    await tester.pumpAndSettle();
    nav.pushNamedAndRemoveUntil('/', (_) => false);
    await tester.pumpAndSettle();

    expect(logs, [
      'PUSH     /  →  /a {id: 7}',
      'PUSH     /a {id: 7}  →  unnamed-page',
      'REPLACE  unnamed-page  →  /b',
      'PUSH     /b  →  DialogRoute<void>',
      'POP      DialogRoute<void>  →  /b',
      'PUSH     /b  →  /',
      // pushNamedAndRemoveUntil reports no route below removed ones.
      'REMOVE   /b  (below: (none))',
      'REMOVE   /a {id: 7}  (below: (none))',
      'REMOVE   /  (below: (none))',
    ]);
  });

  testWidgets('go_router pages show their path pattern and parameters', (
    tester,
  ) async {
    final logs = <String>[];
    final router = GoRouter(
      observers: [NavigationLogger(log: logs.add)],
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Text('home'),
          routes: [
            GoRoute(
              path: 'trade/:symbol',
              builder: (_, s) => Text(s.pathParameters['symbol']!),
            ),
            GoRoute(path: 'done', builder: (_, _) => const Text('done')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    logs.clear();

    router.push('/trade/TCS?qty=5');
    await tester.pumpAndSettle();
    router.pushReplacement('/done');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(logs, [
      'PUSH     /  →  trade/:symbol {symbol: TCS, qty: 5}',
      // go_router uses the pages API, so pushReplacement is a push of the
      // new page followed by removal of the old one.
      'PUSH     trade/:symbol {symbol: TCS, qty: 5}  →  done',
      'REMOVE   trade/:symbol {symbol: TCS, qty: 5}  (below: /)',
      'POP      done  →  /',
    ]);
  });
}
