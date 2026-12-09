import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_app/core/database/database_helper.dart';

/// Opens a fresh in-memory database with the app's schema.
Future<Database> openTestDatabase({int? version}) {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: version ?? DatabaseHelper.databaseVersion,
      onConfigure: DatabaseHelper.onConfigure,
      onCreate: DatabaseHelper.onCreate,
      onUpgrade: DatabaseHelper.onUpgrade,
      singleInstance: false,
    ),
  );
}
