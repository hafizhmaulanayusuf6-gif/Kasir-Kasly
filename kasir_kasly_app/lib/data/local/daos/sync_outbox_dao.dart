import 'package:sqflite/sqflite.dart';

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
}
