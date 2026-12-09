import 'package:get_it/get_it.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  sl.registerSingleton<DatabaseHelper>(DatabaseHelper.instance);
  sl.registerSingletonAsync<Database>(
    () => sl<DatabaseHelper>().database,
  );
  await sl.allReady();
}
