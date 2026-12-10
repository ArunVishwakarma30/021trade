import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton responsible for opening and holding the app's SQLite database.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  static const String _databaseName = 'app_database.db';

  /// v1: no tables. v2: watchlists + watchlist_stocks. v3: wallet + holdings.
  /// v4: orders (order history).
  static const int databaseVersion = 4;

  static const String watchlistsTable = 'watchlists';
  static const String watchlistStocksTable = 'watchlist_stocks';
  static const String walletTable = 'wallet';
  static const String holdingsTable = 'holdings';
  static const String ordersTable = 'orders';

  /// The wallet has a single row with this id.
  static const int walletId = 1;

  /// Starting wallet balance: ₹1,00,000.00 in paise.
  static const int initialWalletBalance = 10000000;

  /// Cached so concurrent first callers share one open, not one each.
  Future<Database>? _database;

  Future<Database> get database =>
      _database ??= _initDatabase().catchError((Object e) {
        _database = null; // allow a retry after a failed open
        throw e;
      });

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

  /// SQLite ships with foreign keys off; turn them on for every connection so
  /// deleting a watchlist cascades to its stocks.
  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> onCreate(Database db, int version) async {
    await _createWatchlistTables(db);
    await _createPortfolioTables(db);
    await _createOrdersTable(db);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Apply each step between oldVersion and newVersion, in order.
    if (oldVersion < 2 && newVersion >= 2) await _createWatchlistTables(db);
    if (oldVersion < 3 && newVersion >= 3) await _createPortfolioTables(db);
    if (oldVersion < 4 && newVersion >= 4) await _createOrdersTable(db);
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

  static Future<void> _createPortfolioTables(Database db) async {
    // Amounts are integer paise.
    await db.execute('''
      CREATE TABLE $walletTable (
        id INTEGER PRIMARY KEY,
        balance INTEGER NOT NULL CHECK (balance >= 0)
      )
    ''');
    await db.insert(walletTable, {
      'id': walletId,
      'balance': initialWalletBalance,
    });
    await db.execute('''
      CREATE TABLE $holdingsTable (
        symbol TEXT PRIMARY KEY,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        avg_cost INTEGER NOT NULL CHECK (avg_cost >= 0)
      )
    ''');
  }

  static Future<void> _createOrdersTable(Database db) async {
    // Append-only history. Amounts in paise; executed_at in UTC epoch ms.
    await db.execute('''
      CREATE TABLE $ordersTable (
        id INTEGER PRIMARY KEY,
        side TEXT NOT NULL CHECK (side IN ('buy', 'sell')),
        symbol TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        price INTEGER NOT NULL CHECK (price > 0),
        value INTEGER NOT NULL,
        balance_after INTEGER NOT NULL CHECK (balance_after >= 0),
        executed_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_orders_executed_at ON $ordersTable (executed_at)',
    );
  }

  /// Closes the database; the next [database] call reopens it.
  Future<void> close() async {
    final db = _database;
    _database = null;
    await (await db)?.close();
  }
}
