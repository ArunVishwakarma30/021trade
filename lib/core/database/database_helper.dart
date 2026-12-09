import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton responsible for opening and holding the app's SQLite database.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  static const String _databaseName = 'app_database.db';

  /// v1: no tables. v2: watchlists + watchlist_stocks.
  static const int databaseVersion = 2;

  static const String watchlistsTable = 'watchlists';
  static const String watchlistStocksTable = 'watchlist_stocks';

  Database? _database;

  Future<Database> get database async {
    return _database ??= await _initDatabase();
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, _databaseName);
    return openDatabase(
      path,
      version: databaseVersion,
      onConfigure: onConfigure,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
  }

  // The callbacks below are public so tests can open an in-memory database
  // with the same schema.

  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> onCreate(Database db, int version) async {
    await _createWatchlistTables(db);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) await _createWatchlistTables(db);
  }

  static Future<void> _createWatchlistTables(Database db) async {
    await db.execute('''
      CREATE TABLE $watchlistsTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $watchlistStocksTable (
        id INTEGER PRIMARY KEY,
        watchlist_id INTEGER NOT NULL
          REFERENCES $watchlistsTable(id) ON DELETE CASCADE,
        symbol TEXT NOT NULL,
        position INTEGER NOT NULL,
        UNIQUE (watchlist_id, symbol)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_watchlist_stocks_position '
      'ON $watchlistStocksTable (watchlist_id, position)',
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
