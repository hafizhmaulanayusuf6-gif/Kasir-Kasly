import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/utils/uuid_generator.dart';
import '../../models/product_model.dart';
import '../../models/sync_outbox_model.dart';
import '../app_database.dart';

class ProductDao {
  ProductDao(this._db);

  final AppDatabase _db;

  Future<List<ProductModel>> getActiveProducts({
    String? category,
    String? query,
  }) async {
    final db = await _db.database;
    final whereParts = <String>['is_deleted = 0'];
    final whereArgs = <Object?>[];

    if (category != null && category.isNotEmpty && category != 'Semua') {
      whereParts.add('category = ?');
      whereArgs.add(category);
    }
    if (query != null && query.trim().isNotEmpty) {
      whereParts.add('LOWER(name) LIKE ?');
      whereArgs.add('%${query.trim().toLowerCase()}%');
    }

    final rows = await db.query(
      'products',
      where: whereParts.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'updated_at DESC, name ASC',
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  Future<void> upsertProductAndEnqueue(ProductModel product) async {
    final db = await _db.database;
    final now = DateTime.now();
    final updated = product.copyWith(updatedAt: now);

    await db.transaction((txn) async {
      await txn.insert(
        'products',
        updated.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final outbox = SyncOutboxModel(
        id: UuidGenerator.v4(),
        entityType: 'product',
        entityId: updated.id,
        payloadJson: jsonEncode(updated.toMap()),
        createdAt: now,
      );
      await txn.insert('sync_outbox', outbox.toMap());
    });
  }

  Future<void> softDeleteProductAndEnqueue(String productId) async {
    final db = await _db.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final deleted = ProductModel.fromMap(rows.first).copyWith(
        isDeleted: true,
        updatedAt: now,
      );
      await txn.update(
        'products',
        deleted.toMap(),
        where: 'id = ?',
        whereArgs: [productId],
      );

      final outbox = SyncOutboxModel(
        id: UuidGenerator.v4(),
        entityType: 'product',
        entityId: deleted.id,
        payloadJson: jsonEncode(deleted.toMap()),
        createdAt: now,
      );
      await txn.insert('sync_outbox', outbox.toMap());
    });
  }

  Future<void> restoreProductsBatch(List<ProductModel> products) async {
    if (products.isEmpty) return;
    final db = await _db.database;
    final batch = db.batch();
    for (final product in products) {
      batch.insert(
        'products',
        product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> seedSampleProductsAndEnqueue(List<ProductModel> products) async {
    if (products.isEmpty) return;
    final db = await _db.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      for (final product in products) {
        final row = product.copyWith(updatedAt: now);
        await txn.insert(
          'products',
          row.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        final outbox = SyncOutboxModel(
          id: UuidGenerator.v4(),
          entityType: 'product',
          entityId: row.id,
          payloadJson: jsonEncode(row.toMap()),
          createdAt: now,
        );
        await txn.insert('sync_outbox', outbox.toMap());
      }
    });
  }
}
