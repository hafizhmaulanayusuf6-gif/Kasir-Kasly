import 'dart:convert';

import '../../../core/utils/uuid_generator.dart';
import '../../models/sync_outbox_model.dart';
import '../../models/transaction_model.dart';
import '../app_database.dart';

class TransactionDao {
  TransactionDao(this._db);

  final AppDatabase _db;

  Future<void> createTransactionAtomic(TransactionModel tx) async {
    final db = await _db.database;
    final nowIso = tx.createdAt.toIso8601String();

    await db.transaction((txn) async {
      for (final item in tx.items) {
        final rows = await txn.query(
          'products',
          columns: ['name', 'stock'],
          where: 'id = ? AND is_deleted = 0',
          whereArgs: [item.productId],
          limit: 1,
        );
        if (rows.isEmpty) {
          throw StateError('Produk "${item.productNameSnapshot}" tidak ditemukan.');
        }
        final currentStock = rows.first['stock']! as int;
        if (currentStock < item.qty) {
          throw StateError(
            'Stok "${item.productNameSnapshot}" tersisa $currentStock, tidak cukup untuk ${item.qty} pcs.',
          );
        }
      }

      await txn.insert('transactions', tx.toMap());

      for (final item in tx.items) {
        await txn.insert('transaction_items', item.toMap());
        final affected = await txn.rawUpdate(
          'UPDATE products SET stock = stock - ?, updated_at = ? WHERE id = ? AND stock >= ?',
          [item.qty, nowIso, item.productId, item.qty],
        );
        if (affected == 0) {
          throw StateError('Gagal memotong stok "${item.productNameSnapshot}".');
        }
      }

      final outbox = SyncOutboxModel(
        id: UuidGenerator.v4(),
        entityType: 'transaction',
        entityId: tx.clientUuid,
        payloadJson: jsonEncode(tx.toSyncPayload()),
        createdAt: tx.createdAt,
      );
      await txn.insert('sync_outbox', outbox.toMap());
    });
  }
}
