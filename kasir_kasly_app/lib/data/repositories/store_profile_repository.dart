import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local/app_database.dart';
import '../local/daos/store_profile_dao.dart';
import '../models/store_profile_model.dart';

abstract class StoreProfileRepository {
  Future<StoreProfileModel?> getProfile();
  Future<void> saveProfile(StoreProfileModel profile);
}

class LocalStoreProfileRepository implements StoreProfileRepository {
  LocalStoreProfileRepository(this._dao);

  final StoreProfileDao _dao;

  @override
  Future<StoreProfileModel?> getProfile() => _dao.getProfile();

  @override
  Future<void> saveProfile(StoreProfileModel profile) =>
      _dao.saveProfileAndEnqueue(profile);
}

final storeProfileRepositoryProvider = Provider<StoreProfileRepository>((ref) {
  return LocalStoreProfileRepository(StoreProfileDao(AppDatabase.instance));
});
