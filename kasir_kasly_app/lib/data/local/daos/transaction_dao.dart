import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/utils/uuid_generator.dart';
import '../../models/pnl_summary_model.dart';
import '../../models/sync_outbox_model.dart';
import '../../models/transaction_model.dart';
import '../app_database.dart';

class TransactionDao {
  TransactionDao(this._db);

  final AppDatabase _db;

  Future<void> createTransactionAtomic(TransactionModel tx) async {
    final db = await _db.database;
    final nowIso = tx.createdAt.toLocal().toIso8601String();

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
          throw StateError(
            'Produk "${item.productNameSnapshot}" tidak ditemukan.',
          );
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
          throw StateError(
            'Gagal memotong stok "${item.productNameSnapshot}".',
          );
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

  Future<List<TransactionModel>> getTransactionsByPeriod(
    ReportPeriod period, {
    DateTime? now,
  }) async {
    final db = await _db.database;
    final range = period.resolveRange(now: now);

    final txRows = await db.query(
      'transactions',
      where: range.isBounded ? 'created_at >= ? AND created_at < ?' : null,
      whereArgs: range.isBounded
          ? [
              range.start!.toIso8601String(),
              range.endExclusive!.toIso8601String(),
            ]
          : null,
      orderBy: 'created_at DESC',
    );

    if (txRows.isEmpty) return const [];
    return _hydrateItems(db, txRows);
  }

  Future<TransactionPageResult> getTransactionsPage(
    TransactionQueryFilter filter, {
    DateTime? now,
  }) async {
    final db = await _db.database;
    final range = filter.period.resolveRange(now: now);
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (range.isBounded) {
      whereParts.add('created_at >= ? AND created_at < ?');
      whereArgs.addAll([
        range.start!.toIso8601String(),
        range.endExclusive!.toIso8601String(),
      ]);
    }

    final query = filter.searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      whereParts.add(
        '(LOWER(receipt_code) LIKE ? OR LOWER(customer_name) LIKE ?)',
      );
      final pattern = '%$query%';
      whereArgs.addAll([pattern, pattern]);
    }

    if (filter.paymentMethod != null) {
      whereParts.add('payment_method = ?');
      whereArgs.add(filter.paymentMethod!.code);
    }

    if (filter.syncStatus != null && filter.syncStatus!.isNotEmpty) {
      whereParts.add('sync_status = ?');
      whereArgs.add(filter.syncStatus);
    }

    final whereClause = whereParts.isEmpty ? null : whereParts.join(' AND ');
    final countResult = await db.rawQuery(
      whereClause == null
          ? 'SELECT COUNT(*) FROM transactions'
          : 'SELECT COUNT(*) FROM transactions WHERE $whereClause',
      whereArgs,
    );
    final totalMatched = Sqflite.firstIntValue(countResult) ?? 0;
    if (totalMatched == 0 || filter.offset >= totalMatched) {
      return TransactionPageResult(
        items: const [],
        totalMatchedCount: totalMatched,
        hasMore: false,
      );
    }

    final txRows = await db.query(
      'transactions',
      where: whereClause,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: filter.sortOrder.orderBySql,
      limit: filter.limit,
      offset: filter.offset,
    );

    final items = txRows.isEmpty
        ? const <TransactionModel>[]
        : await _hydrateItems(db, txRows);

    return TransactionPageResult(
      items: items,
      totalMatchedCount: totalMatched,
      hasMore: filter.offset + items.length < totalMatched,
    );
  }

  Future<List<TransactionModel>> _hydrateItems(
    Database db,
    List<Map<String, Object?>> txRows,
  ) async {
    final uuids = txRows.map((row) => row['client_uuid']! as String).toList();
    final placeholders = List.filled(uuids.length, '?').join(', ');
    final itemRows = await db.query(
      'transaction_items',
      where: 'transaction_uuid IN ($placeholders)',
      whereArgs: uuids,
    );

    final itemsByTx = <String, List<TransactionItemModel>>{};
    for (final row in itemRows) {
      final item = TransactionItemModel.fromMap(row);
      itemsByTx.putIfAbsent(item.transactionUuid, () => []).add(item);
    }

    return txRows
        .map(
          (row) => TransactionModel.fromMap(
            row,
            items: itemsByTx[row['client_uuid']! as String] ?? const [],
          ),
        )
        .toList();
  }

  Future<PnlSummaryModel> getPnlSummaryByPeriod(
    ReportPeriod period, {
    DateTime? now,
  }) async {
    final db = await _db.database;
    final range = period.resolveRange(now: now);
    final whereClause =
        range.isBounded ? 'WHERE t.created_at >= ? AND t.created_at < ?' : '';
    final args = range.isBounded
        ? [
            range.start!.toIso8601String(),
            range.endExclusive!.toIso8601String(),
          ]
        : <Object?>[];

    final txAgg = await db.rawQuery('''
      SELECT
        COUNT(*) AS transaction_count,
        COALESCE(SUM(t.total), 0) AS revenue,
        COALESCE(SUM(t.discount), 0) AS total_discount,
        COALESCE(SUM(t.tax), 0) AS total_tax,
        MIN(t.created_at) AS earliest_at,
        MAX(t.created_at) AS latest_at
      FROM transactions t
      $whereClause
    ''', args);

    // Aggregate COGS strictly from transaction_items.unit_cost_price snapshot.
    final itemAgg = await db.rawQuery('''
      SELECT
        COALESCE(SUM(ti.qty), 0) AS total_items_sold,
        COALESCE(SUM(ti.qty * ti.unit_cost_price), 0) AS total_cogs
      FROM transaction_items ti
      INNER JOIN transactions t ON t.client_uuid = ti.transaction_uuid
      $whereClause
    ''', args);

    final txRow = txAgg.first;
    final itemRow = itemAgg.first;
    final earliestRaw = txRow['earliest_at'] as String?;
    final latestRaw = txRow['latest_at'] as String?;

    return PnlSummaryModel(
      period: period,
      revenue: (txRow['revenue'] as num?)?.toInt() ?? 0,
      totalCogs: (itemRow['total_cogs'] as num?)?.toInt() ?? 0,
      totalDiscount: (txRow['total_discount'] as num?)?.toInt() ?? 0,
      totalTax: (txRow['total_tax'] as num?)?.toInt() ?? 0,
      transactionCount: (txRow['transaction_count'] as num?)?.toInt() ?? 0,
      totalItemsSold: (itemRow['total_items_sold'] as num?)?.toInt() ?? 0,
      earliestTransactionAt:
          earliestRaw == null ? null : DateTime.parse(earliestRaw).toLocal(),
      latestTransactionAt:
          latestRaw == null ? null : DateTime.parse(latestRaw).toLocal(),
    );
  }

  Future<void> markTransactionsSynced(List<String> clientUuids) async {
    if (clientUuids.isEmpty) return;
    final db = await _db.database;
    final placeholders = List.filled(clientUuids.length, '?').join(', ');
    await db.rawUpdate(
      "UPDATE transactions SET sync_status = 'synced' WHERE client_uuid IN ($placeholders)",
      clientUuids,
    );
  }

  Future<void> restoreTransactionsBatch(
    List<TransactionModel> transactions,
  ) async {
    if (transactions.isEmpty) return;
    final db = await _db.database;
    await db.transaction((txn) async {
      for (final tx in transactions) {
        final syncedMap = {...tx.toMap(), 'sync_status': 'synced'};
        await txn.insert(
          'transactions',
          syncedMap,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        for (final item in tx.items) {
          await txn.insert(
            'transaction_items',
            item.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    });
  }
}
