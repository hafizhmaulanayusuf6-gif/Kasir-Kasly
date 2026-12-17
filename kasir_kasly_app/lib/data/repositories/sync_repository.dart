import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../local/app_database.dart';
import '../local/daos/product_dao.dart';
import '../local/daos/sync_outbox_dao.dart';
import '../local/daos/transaction_dao.dart';
import '../remote/auth_remote_source.dart';
import '../remote/sync_remote_source.dart';

class SyncBatchResult {
  const SyncBatchResult({
    this.syncedProducts = 0,
    this.syncedTransactions = 0,
    this.skippedTransactions = 0,
    this.remainingPending = 0,
  });

  final int syncedProducts;
  final int syncedTransactions;
  final int skippedTransactions;
  final int remainingPending;

  int get totalProcessed =>
      syncedProducts + syncedTransactions + skippedTransactions;
}

class RestoreResult {
  const RestoreResult({
    required this.restoredProducts,
    required this.restoredTransactions,
  });

  final int restoredProducts;
  final int restoredTransactions;
}

abstract class SyncRepository {
  Future<AuthSession?> getStoredSession();
  Future<AuthSession> signIn({required String email, required String password});
  Future<void> signOut();
  Future<int> getPendingOutboxCount();
  Future<SyncBatchResult> syncPendingOutbox({
    bool manualTrigger = false,
    DateTime? now,
  });
  Future<RestoreResult> restoreFromCloud();
}

class LocalCloudSyncRepository implements SyncRepository {
  LocalCloudSyncRepository({
    required this.authSource,
    required this.syncSource,
    required this.outboxDao,
    required this.productDao,
    required this.transactionDao,
  });

  static const int maxBatchSize = 25;

  final AuthRemoteSource authSource;
  final SyncRemoteSource syncSource;
  final SyncOutboxDao outboxDao;
  final ProductDao productDao;
  final TransactionDao transactionDao;

  @override
  Future<AuthSession?> getStoredSession() => authSource.readStoredSession();

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) =>
      authSource.signInWithPassword(email: email, password: password);

  @override
  Future<void> signOut() => authSource.signOut();

  @override
  Future<int> getPendingOutboxCount() => outboxDao.countPending();

  @override
  Future<SyncBatchResult> syncPendingOutbox({
    bool manualTrigger = false,
    DateTime? now,
  }) async {
    final session = await authSource.refreshSessionIfNeeded();
    if (session == null) {
      throw StateError('Silakan login akun Supabase dulu untuk backup cloud.');
    }

    var syncedProducts = 0;
    var syncedTransactions = 0;
    var skippedTransactions = 0;

    // 1. Sync pending products in batches of <= 25 (deduped by entityId, latest wins).
    final productOutbox = await outboxDao.getDueItems(
      entityType: 'product',
      limit: maxBatchSize,
      now: now,
      ignoreBackoff: manualTrigger,
    );
    if (productOutbox.isNotEmpty) {
      final latestById = <String, Map<String, Object?>>{};
      for (final item in productOutbox) {
        final decoded =
            Map<String, Object?>.from(jsonDecode(item.payloadJson) as Map);
        latestById[item.entityId] = decoded;
      }

      try {
        final syncedIds =
            await syncSource.syncProducts(latestById.values.toList());
        final syncedSet = syncedIds.toSet();
        final doneOutboxIds = productOutbox
            .where((o) => syncedSet.contains(o.entityId))
            .map((o) => o.id)
            .toList();
        await outboxDao.deleteByIds(doneOutboxIds);
        syncedProducts = syncedIds.length;
      } catch (e) {
        await outboxDao.markFailed(
          items: productOutbox,
          errorMessage: e.toString(),
          now: now,
        );
        rethrow;
      }
    }

    // 2. Sync pending transactions in batches of <= 25 (idempotent via client_uuid).
    final txOutbox = await outboxDao.getDueItems(
      entityType: 'transaction',
      limit: maxBatchSize,
      now: now,
      ignoreBackoff: manualTrigger,
    );
    if (txOutbox.isNotEmpty) {
      final payloads = txOutbox
          .map(
            (item) =>
                Map<String, Object?>.from(jsonDecode(item.payloadJson) as Map),
          )
          .toList();

      try {
        final res = await syncSource.syncTransactions(payloads);
        final completedUuids = res.completedUuids;
        final doneOutboxIds = txOutbox
            .where((o) => completedUuids.contains(o.entityId))
            .map((o) => o.id)
            .toList();
        await outboxDao.deleteByIds(doneOutboxIds);
        await transactionDao.markTransactionsSynced(completedUuids.toList());
        syncedTransactions = res.syncedUuids.length;
        skippedTransactions = res.skippedUuids.length;
      } catch (e) {
        await outboxDao.markFailed(
          items: txOutbox,
          errorMessage: e.toString(),
          now: now,
        );
        rethrow;
      }
    }

    final remaining = await outboxDao.countPending();
    return SyncBatchResult(
      syncedProducts: syncedProducts,
      syncedTransactions: syncedTransactions,
      skippedTransactions: skippedTransactions,
      remainingPending: remaining,
    );
  }

  @override
  Future<RestoreResult> restoreFromCloud() async {
    final session = await authSource.refreshSessionIfNeeded();
    if (session == null) {
      throw StateError('Silakan login akun Supabase dulu untuk pulihkan data.');
    }

    final snapshot = await syncSource.fetchBackupSnapshot();
    await productDao.restoreProductsBatch(snapshot.products);
    await transactionDao.restoreTransactionsBatch(snapshot.transactions);

    return RestoreResult(
      restoredProducts: snapshot.products.length,
      restoredTransactions: snapshot.transactions.length,
    );
  }
}

final authRemoteSourceProvider = Provider<AuthRemoteSource>((ref) {
  return SupabaseAuthRemoteSource();
});

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  final authSource = ref.watch(authRemoteSourceProvider);
  final apiClient = ApiClient(
    getAccessToken: () async =>
        (await authSource.refreshSessionIfNeeded())?.accessToken,
  );
  final db = AppDatabase.instance;
  return LocalCloudSyncRepository(
    authSource: authSource,
    syncSource: VercelSyncRemoteSource(apiClient),
    outboxDao: SyncOutboxDao(db),
    productDao: ProductDao(db),
    transactionDao: TransactionDao(db),
  );
});
