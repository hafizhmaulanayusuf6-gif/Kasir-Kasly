import 'package:sqflite/sqflite.dart';

import '../../models/sync_outbox_model.dart';
import '../app_database.dart';

class SyncOutboxDao {
  SyncOutboxDao(this._db);

  final AppDatabase _db;

  Future<int> countPending() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) FROM sync_outbox WHERE status IN ('pending', 'failed')",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<SyncOutboxModel>> getDueItems({
    required String entityType,
    int limit = 25,
    DateTime? now,
    bool ignoreBackoff = false,
  }) async {
    final db = await _db.database;
    final nowIso = (now ?? DateTime.now()).toIso8601String();
    final where = ignoreBackoff
        ? "entity_type = ? AND status IN ('pending', 'failed')"
        : "entity_type = ? AND status IN ('pending', 'failed') AND (next_retry_at IS NULL OR next_retry_at <= ?)";
    final args = ignoreBackoff ? [entityType] : [entityType, nowIso];

    final rows = await db.query(
      'sync_outbox',
      where: where,
      whereArgs: args,
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(SyncOutboxModel.fromMap).toList();
  }

  Future<void> deleteByIds(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db.database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    await db.delete(
      'sync_outbox',
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
  }

  Future<void> markFailed({
    required List<SyncOutboxModel> items,
    required String errorMessage,
    DateTime? now,
  }) async {
    if (items.isEmpty) return;
    final db = await _db.database;
    final currentTime = now ?? DateTime.now();

    final batch = db.batch();
    for (final item in items) {
      final nextRetryCount = item.retryCount + 1;
      final delaySeconds = calculateBackoffSeconds(nextRetryCount);
      final nextRetryAt =
          currentTime.add(Duration(seconds: delaySeconds)).toIso8601String();
      batch.update(
        'sync_outbox',
        {
          'status': 'failed',
          'retry_count': nextRetryCount,
          'next_retry_at': nextRetryAt,
          'last_error': errorMessage,
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Exponential backoff: 15s, 30s, 60s, 120s, 240s, capped at 1800s (30 min).
  static int calculateBackoffSeconds(int retryCount) {
    final shift = (retryCount - 1).clamp(0, 7);
    final seconds = 15 * (1 << shift);
    return seconds > 1800 ? 1800 : seconds;
  }
}
