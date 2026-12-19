import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/store_profile_model.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const String _dbName = 'kasir_kasly.db';
  static const int _dbVersion = 2;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, _dbName);
    _database = await openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        sell_price INTEGER NOT NULL,
        cost_price INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        client_uuid TEXT PRIMARY KEY,
        receipt_code TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        subtotal INTEGER NOT NULL,
        discount INTEGER NOT NULL,
        tax INTEGER NOT NULL,
        total INTEGER NOT NULL,
        total_cogs INTEGER NOT NULL,
        gross_profit INTEGER NOT NULL,
        net_profit INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE transaction_items (
        id TEXT PRIMARY KEY,
        transaction_uuid TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name_snapshot TEXT NOT NULL,
        qty INTEGER NOT NULL,
        unit_sell_price INTEGER NOT NULL,
        unit_cost_price INTEGER NOT NULL,
        FOREIGN KEY (transaction_uuid) REFERENCES transactions (client_uuid) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_outbox (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        retry_count INTEGER NOT NULL DEFAULT 0,
        next_retry_at TEXT,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await _createStoreProfileTable(db);

    await db.execute(
      'CREATE INDEX idx_products_active_cat ON products (is_deleted, category)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_created_at ON transactions (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_outbox_status ON sync_outbox (status, created_at)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createStoreProfileTable(db);
      final existingProducts = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM products'),
          ) ??
          0;
      final existingTx = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM transactions'),
          ) ??
          0;
      // Existing v1 installs keep direct access to POS with their prior 10% tax default.
      if (existingProducts > 0 || existingTx > 0) {
        final migrated = StoreProfileModel(
          storeName: 'Kasir Kasly',
          businessType: StoreProfileModel.businessKuliner,
          taxRatePercent: 10,
          isSetupCompleted: true,
          updatedAt: DateTime.now(),
        );
        await db.insert(
          'store_profile',
          migrated.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  Future<void> _createStoreProfileTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS store_profile (
        id TEXT PRIMARY KEY,
        store_name TEXT NOT NULL,
        business_type TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '',
        tax_rate_percent INTEGER NOT NULL DEFAULT 0,
        is_setup_completed INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> clearLocalBusinessData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transaction_items');
      await txn.delete('transactions');
      await txn.delete('products');
      await txn.delete('sync_outbox');
      await txn.delete('store_profile');
    });
  }
}
