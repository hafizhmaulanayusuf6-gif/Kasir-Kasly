import '../../core/network/api_client.dart';
import '../models/product_model.dart';
import '../models/store_profile_model.dart';
import '../models/transaction_model.dart';

class TransactionSyncResponse {
  const TransactionSyncResponse({
    required this.syncedUuids,
    required this.skippedUuids,
  });

  final List<String> syncedUuids;
  final List<String> skippedUuids;

  Set<String> get completedUuids => {...syncedUuids, ...skippedUuids};
}

class BatchSyncResponse {
  const BatchSyncResponse({
    this.syncedProfile = false,
    this.syncedProductIds = const [],
    this.syncedTransactionUuids = const [],
    this.skippedTransactionUuids = const [],
  });

  final bool syncedProfile;
  final List<String> syncedProductIds;
  final List<String> syncedTransactionUuids;
  final List<String> skippedTransactionUuids;

  Set<String> get completedTransactionUuids => {
        ...syncedTransactionUuids,
        ...skippedTransactionUuids,
      };
}

class CloudBackupSnapshot {
  const CloudBackupSnapshot({
    this.storeProfile,
    required this.products,
    required this.transactions,
  });

  final StoreProfileModel? storeProfile;
  final List<ProductModel> products;
  final List<TransactionModel> transactions;
}

abstract class SyncRemoteSource {
  Future<TransactionSyncResponse> syncTransactions(
    List<Map<String, Object?>> transactions,
  );
  Future<List<String>> syncProducts(List<Map<String, Object?>> products);
  Future<void> syncStoreProfile(Map<String, Object?> profile);
  Future<BatchSyncResponse> syncBatch({
    Map<String, Object?>? storeProfile,
    List<Map<String, Object?>> products = const [],
    List<Map<String, Object?>> transactions = const [],
  });
  Future<CloudBackupSnapshot> fetchBackupSnapshot();
}

class VercelSyncRemoteSource implements SyncRemoteSource {
  VercelSyncRemoteSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<TransactionSyncResponse> syncTransactions(
    List<Map<String, Object?>> transactions,
  ) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/api/sync/transactions',
      data: {'transactions': transactions},
    );
    final body = response.data ?? const {};
    return TransactionSyncResponse(
      syncedUuids: _stringList(body['syncedUuids']),
      skippedUuids: _stringList(body['skippedUuids']),
    );
  }

  @override
  Future<List<String>> syncProducts(List<Map<String, Object?>> products) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/api/sync/products',
      data: {'products': products},
    );
    final body = response.data ?? const {};
    return _stringList(body['syncedIds']);
  }

  @override
  Future<void> syncStoreProfile(Map<String, Object?> profile) async {
    await _apiClient.dio.post<Map<String, dynamic>>(
      '/api/sync/profile',
      data: profile,
    );
  }

  @override
  Future<BatchSyncResponse> syncBatch({
    Map<String, Object?>? storeProfile,
    List<Map<String, Object?>> products = const [],
    List<Map<String, Object?>> transactions = const [],
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/api/sync/batch',
      data: {
        'storeProfile': ?storeProfile,
        if (products.isNotEmpty) 'products': products,
        if (transactions.isNotEmpty) 'transactions': transactions,
      },
    );
    final body = response.data ?? const {};
    return BatchSyncResponse(
      syncedProfile: body['syncedProfile'] == true,
      syncedProductIds: _stringList(body['syncedProductIds']),
      syncedTransactionUuids: _stringList(body['syncedTransactionUuids']),
      skippedTransactionUuids: _stringList(body['skippedTransactionUuids']),
    );
  }

  @override
  Future<CloudBackupSnapshot> fetchBackupSnapshot() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/api/backup/snapshot',
    );
    final body = response.data ?? const {};
    final rawProfile = body['storeProfile'];
    final rawProducts = (body['products'] as List?) ?? const [];
    final rawTransactions = (body['transactions'] as List?) ?? const [];

    final storeProfile = rawProfile is Map
        ? StoreProfileModel.fromMap(
            Map<String, Object?>.from(rawProfile)
              ..['is_setup_completed'] = true,
          )
        : null;

    final products = rawProducts.map((entry) {
      final map = Map<String, Object?>.from(entry as Map);
      final rawDeleted = map['is_deleted'];
      map['is_deleted'] =
          rawDeleted is bool ? (rawDeleted ? 1 : 0) : rawDeleted;
      return ProductModel.fromMap(map);
    }).toList();

    final transactions = rawTransactions.map((entry) {
      final map = Map<String, Object?>.from(entry as Map);
      final rawItems = (map['items'] as List?) ?? const [];
      final items = rawItems
          .map(
            (i) => TransactionItemModel.fromMap(
              Map<String, Object?>.from(i as Map),
            ),
          )
          .toList();
      return TransactionModel.fromMap(map, items: items);
    }).toList();

    return CloudBackupSnapshot(
      storeProfile: storeProfile,
      products: products,
      transactions: transactions,
    );
  }

  List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList();
  }
}
