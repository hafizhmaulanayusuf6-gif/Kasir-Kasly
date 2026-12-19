import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/utils/uuid_generator.dart';
import '../../models/store_profile_model.dart';
import '../../models/sync_outbox_model.dart';
import '../app_database.dart';

class StoreProfileDao {
  StoreProfileDao(this._db);

  final AppDatabase _db;

  Future<StoreProfileModel?> getProfile() async {
    final db = await _db.database;
    final rows = await db.query(
      'store_profile',
      where: 'id = ?',
      whereArgs: const ['default'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return StoreProfileModel.fromMap(rows.first);
  }

  Future<void> saveProfileAndEnqueue(StoreProfileModel profile) async {
    final db = await _db.database;
    final now = DateTime.now();
    final updated = profile.copyWith(updatedAt: now);

    await db.transaction((txn) async {
      await txn.insert(
        'store_profile',
        updated.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final outbox = SyncOutboxModel(
        id: UuidGenerator.v4(),
        entityType: 'store_profile',
        entityId: 'default',
        payloadJson: jsonEncode(updated.toSyncPayload()),
        createdAt: now,
      );
      await txn.insert('sync_outbox', outbox.toMap());
    });
  }

  Future<void> restoreProfile(StoreProfileModel profile) async {
    final db = await _db.database;
    await db.insert(
      'store_profile',
      profile.copyWith(isSetupCompleted: true).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
