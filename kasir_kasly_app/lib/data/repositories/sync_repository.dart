import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../local/app_database.dart';
import '../local/daos/product_dao.dart';
import '../local/daos/store_profile_dao.dart';
import '../local/daos/sync_outbox_dao.dart';
import '../local/daos/transaction_dao.dart';
import '../models/store_profile_model.dart';
import '../remote/auth_remote_source.dart';
import '../remote/sync_remote_source.dart';

class SyncBatchResult {
  const SyncBatchResult({
    this.syncedProfile = false,
    this.syncedProducts = 0,
    this.syncedTransactions = 0,
    this.skippedTransactions = 0,
    this.remainingPending = 0,
  });

  final bool syncedProfile;
  final int syncedProducts;
  final int syncedTransactions;
  final int skippedTransactions;
  final int remainingPending;

  int get totalProcessed =>
      (syncedProfile ? 1 : 0) +
      syncedProducts +
      syncedTransactions +
      skippedTransactions;
}

class RestoreResult {
  const RestoreResult({
    this.restoredProfile,
    required this.restoredProducts,
    required this.restoredTransactions,
  });

  final StoreProfileModel? restoredProfile;
  final int restoredProducts;
  final int restoredTransactions;
}

abstract class SyncRepository {
  Future<AuthSession?> getStoredSession();
  Future<AuthSession> signIn({required String email, required String password});
  Future<SignUpResult> signUp({
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<void> clearLocalDataForAccountSwitch();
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
    required this.storeProfileDao,
    required this.database,
  });

  static const int maxBatchSize = 25;

  final AuthRemoteSource authSource;
  final SyncRemoteSource syncSource;
  final SyncOutboxDao outboxDao;
  final ProductDao productDao;
  final TransactionDao transactionDao;
  final StoreProfileDao storeProfileDao;
  final AppDatabase database;

  @override
  Future<AuthSession?> getStoredSession() => authSource.readStoredSession();

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) =>
      authSource.signInWithPassword(email: email, password: password);

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
  }) =>
      authSource.signUpWithPassword(email: email, password: password);

  @override
  Future<void> signOut() => authSource.signOut();

  @override
  Future<void> clearLocalDataForAccountSwitch() =>
      database.clearLocalBusinessData();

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

    final outboxLists = await Future.wait([
      outboxDao.getDueItems(
        entityType: 'store_profile',
        limit: maxBatchSize,
        now: now,
        ignoreBackoff: manualTrigger,
      ),
      outboxDao.getDueItems(
        entityType: 'product',
        limit: maxBatchSize,
        now: now,
        ignoreBackoff: manualTrigger,
      ),
      outboxDao.getDueItems(
        entityType: 'transaction',
        limit: maxBatchSize,
        now: now,
        ignoreBackoff: manualTrigger,
      ),
    ]);

    final profileOutbox = outboxLists[0];
    final productOutbox = outboxLists[1];
    final txOutbox = outboxLists[2];

    if (profileOutbox.isEmpty && productOutbox.isEmpty && txOutbox.isEmpty) {
      final remaining = await outboxDao.countPending();
      return SyncBatchResult(remainingPending: remaining);
    }

    final latestProfilePayload = profileOutbox.isNotEmpty
        ? Map<String, Object?>.from(
            jsonDecode(profileOutbox.last.payloadJson) as Map,
          )
        : null;

    final latestProductById = <String, Map<String, Object?>>{};
    for (final item in productOutbox) {
      latestProductById[item.entityId] = Map<String, Object?>.from(
        jsonDecode(item.payloadJson) as Map,
      );
    }

    final txPayloads = txOutbox
        .map(
          (item) => Map<String, Object?>.from(
            jsonDecode(item.payloadJson) as Map,
          ),
        )
        .toList();

    var syncedProfile = false;
    var syncedProducts = 0;
    var syncedTransactions = 0;
    var skippedTransactions = 0;

    try {
      // Single HTTP POST combining profile + products + transactions.
      final res = await syncSource.syncBatch(
        storeProfile: latestProfilePayload,
        products: latestProductById.values.toList(),
        transactions: txPayloads,
      );

      final doneOutboxIds = <String>[];
      if (res.syncedProfile && profileOutbox.isNotEmpty) {
        doneOutboxIds.addAll(profileOutbox.map((o) => o.id));
        syncedProfile = true;
      }

      if (res.syncedProductIds.isNotEmpty && productOutbox.isNotEmpty) {
        final syncedProductSet = res.syncedProductIds.toSet();
        doneOutboxIds.addAll(
          productOutbox
              .where((o) => syncedProductSet.contains(o.entityId))
              .map((o) => o.id),
        );
        syncedProducts = res.syncedProductIds.length;
      }

      final completedTxUuids = res.completedTransactionUuids;
      if (completedTxUuids.isNotEmpty && txOutbox.isNotEmpty) {
        doneOutboxIds.addAll(
          txOutbox
              .where((o) => completedTxUuids.contains(o.entityId))
              .map((o) => o.id),
        );
        await transactionDao.markTransactionsSynced(completedTxUuids.toList());
        syncedTransactions = res.syncedTransactionUuids.length;
        skippedTransactions = res.skippedTransactionUuids.length;
      }

      await outboxDao.deleteByIds(doneOutboxIds);
    } catch (e) {
      await outboxDao.markFailed(
        items: [...profileOutbox, ...productOutbox, ...txOutbox],
        errorMessage: e.toString(),
        now: now,
      );
      rethrow;
    }

    final remaining = await outboxDao.countPending();
    return SyncBatchResult(
      syncedProfile: syncedProfile,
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
    if (snapshot.storeProfile != null) {
      await storeProfileDao.restoreProfile(snapshot.storeProfile!);
    }
    await productDao.restoreProductsBatch(snapshot.products);
    await transactionDao.restoreTransactionsBatch(snapshot.transactions);

    return RestoreResult(
      restoredProfile: snapshot.storeProfile,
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
    storeProfileDao: StoreProfileDao(db),
    database: db,
  );
});
