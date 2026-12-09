import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/watchlist/presentation/cubit/watchlists_cubit.dart';

void main() {
  late WatchlistsCubit cubit;

  setUp(() => cubit = WatchlistsCubit());
  tearDown(() => cubit.close());

  test('create, rename, delete', () {
    final a = cubit.create('  Tech  ')!;
    final b = cubit.create('Banks')!;
    expect(cubit.create('   '), isNull);
    expect(cubit.state.watchlists.map((w) => w.name), ['Tech', 'Banks']);
    expect(a, isNot(b));

    cubit.rename(a, 'IT');
    expect(cubit.state.byId(a)!.name, 'IT');
    cubit.rename(a, ' ');
    expect(cubit.state.byId(a)!.name, 'IT');

    cubit.delete(a);
    expect(cubit.state.byId(a), isNull);
    expect(cubit.state.watchlists.single.id, b);
  });

  test('isNameTaken is case-insensitive and can exclude a list', () {
    final a = cubit.create('Tech')!;
    expect(cubit.isNameTaken(' tech '), isTrue);
    expect(cubit.isNameTaken('tech', exceptId: a), isFalse);
    expect(cubit.isNameTaken('Banks'), isFalse);
  });

  test('add (no duplicates), remove, re-insert at index, move', () {
    final id = cubit.create('W')!;
    for (final s in ['TCS', 'INFY', 'SBIN', 'TCS']) {
      cubit.addSymbol(id, s);
    }
    expect(cubit.state.byId(id)!.symbols, ['TCS', 'INFY', 'SBIN']);

    cubit.removeSymbol(id, 'INFY');
    expect(cubit.state.byId(id)!.symbols, ['TCS', 'SBIN']);
    cubit.addSymbol(id, 'INFY', index: 1);
    expect(cubit.state.byId(id)!.symbols, ['TCS', 'INFY', 'SBIN']);

    cubit.moveSymbol(id, 0, 2);
    expect(cubit.state.byId(id)!.symbols, ['INFY', 'SBIN', 'TCS']);
    cubit.moveSymbol(id, 2, 0);
    expect(cubit.state.byId(id)!.symbols, ['TCS', 'INFY', 'SBIN']);
  });

  test('changes to one list do not affect others', () {
    final a = cubit.create('A')!;
    final b = cubit.create('B')!;
    cubit.addSymbol(a, 'ITC');
    expect(cubit.state.byId(b)!.symbols, isEmpty);
  });
}
