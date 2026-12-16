import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/product_model.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const String _dbName = 'kasir_kasly.db';
  static const int _dbVersion = 1;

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

    await db.execute(
      'CREATE INDEX idx_products_active_cat ON products (is_deleted, category)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_created_at ON transactions (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_outbox_status ON sync_outbox (status, created_at)',
    );

    await _seedInitialProducts(db);
  }

  Future<void> _seedInitialProducts(Database db) async {
    final now = DateTime.now();
    final seeds = [
      ProductModel(
        id: 'seed-pisang-goreng-keju',
        name: 'Pisang Goreng Keju',
        category: 'Snack',
        sellPrice: 12000,
        costPrice: 6000,
        stock: 20,
        updatedAt: now,
      ),
      ProductModel(
        id: 'seed-kentang-goreng',
        name: 'Kentang Goreng',
        category: 'Snack',
        sellPrice: 15000,
        costPrice: 7000,
        stock: 23,
        updatedAt: now,
      ),
      ProductModel(
        id: 'seed-air-mineral-600l',
        name: 'Air Mineral 600 L',
        category: 'Minuman',
        sellPrice: 5000,
        costPrice: 2500,
        stock: 98,
        updatedAt: now,
      ),
      ProductModel(
        id: 'seed-matcha-latte-ice',
        name: 'Matcha Latte Ice',
        category: 'Minuman',
        sellPrice: 22000,
        costPrice: 10000,
        stock: 30,
        updatedAt: now,
      ),
      ProductModel(
        id: 'seed-nasi-goreng-spesial',
        name: 'Nasi Goreng Spesial',
        category: 'Makanan',
        sellPrice: 25000,
        costPrice: 12000,
        stock: 24,
        updatedAt: now,
      ),
      ProductModel(
        id: 'seed-ayam-geprek-sambal',
        name: 'Ayam Geprek Sambal',
        category: 'Makanan',
        sellPrice: 20000,
        costPrice: 10000,
        stock: 29,
        updatedAt: now,
      ),
    ];

    final batch = db.batch();
    for (final product in seeds) {
      batch.insert(
        'products',
        product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }
}
