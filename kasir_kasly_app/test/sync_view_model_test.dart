import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/core/network/connectivity_monitor.dart';
import 'package:kasir_kasly_app/data/local/daos/sync_outbox_dao.dart';
import 'package:kasir_kasly_app/data/remote/auth_remote_source.dart';
import 'package:kasir_kasly_app/data/repositories/sync_repository.dart';
import 'package:kasir_kasly_app/features/sync/viewmodel/sync_view_model.dart';

class FakeConnectivityMonitor implements ConnectivityMonitor {
  FakeConnectivityMonitor(this._online);

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  Future<void> dispose() => _controller.close();
}

class FakeSyncRepository implements SyncRepository {
  FakeSyncRepository({this.storedSession, this.pending = 0});

  AuthSession? storedSession;
  int pending;
  int syncCalls = 0;
  int restoreCalls = 0;
  bool shouldFailSync = false;

  @override
  Future<AuthSession?> getStoredSession() async => storedSession;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    storedSession = AuthSession(
      accessToken: 'jwt-token',
      refreshToken: 'refresh-token',
      userId: 'user-1',
      email: email,
    );
    return storedSession!;
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
  }) async {
    final session = await signIn(email: email, password: password);
    return SignUpResult(session: session, requiresEmailConfirmation: false);
  }

  @override
  Future<void> signOut() async {
    storedSession = null;
  }

  @override
  Future<void> clearLocalDataForAccountSwitch() async {
    pending = 0;
  }

  @override
  Future<int> getPendingOutboxCount() async => pending;

  @override
  Future<SyncBatchResult> syncPendingOutbox({
    bool manualTrigger = false,
    DateTime? now,
  }) async {
    syncCalls++;
    if (shouldFailSync) {
      throw StateError('Network timeout');
    }
    final synced = pending;
    pending = 0;
    return SyncBatchResult(
      syncedTransactions: synced,
      remainingPending: 0,
    );
  }

  @override
  Future<RestoreResult> restoreFromCloud() async {
    restoreCalls++;
    return const RestoreResult(restoredProducts: 6, restoredTransactions: 3);
  }
}

void main() {
  test('exponential backoff scales 15s -> 30s -> 60s and caps at 1800s', () {
    expect(SyncOutboxDao.calculateBackoffSeconds(1), 15);
    expect(SyncOutboxDao.calculateBackoffSeconds(2), 30);
    expect(SyncOutboxDao.calculateBackoffSeconds(3), 60);
    expect(SyncOutboxDao.calculateBackoffSeconds(4), 120);
    expect(SyncOutboxDao.calculateBackoffSeconds(10), 1800);
  });

  test('offline-resilient session stays loaded offline and auto-syncs when online',
      () async {
    final connectivity = FakeConnectivityMonitor(false);
    final syncRepo = FakeSyncRepository(
      storedSession: const AuthSession(
        accessToken: 'saved-jwt',
        refreshToken: 'saved-refresh',
        userId: 'u1',
        email: 'kasir@toko.id',
      ),
      pending: 2,
    );

    final container = ProviderContainer(
      overrides: [
        connectivityMonitorProvider.overrideWithValue(connectivity),
        syncRepositoryProvider.overrideWithValue(syncRepo),
      ],
    );
    addTearDown(() async {
      await connectivity.dispose();
      container.dispose();
    });

    // Init while offline: session kept, no sync attempted
    container.read(syncViewModelProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    var state = container.read(syncViewModelProvider);
    expect(state.isOnline, isFalse);
    expect(state.isSignedIn, isTrue);
    expect(state.session?.email, 'kasir@toko.id');
    expect(state.pendingCount, 2);
    expect(syncRepo.syncCalls, 0);

    // Device comes back online -> auto-sync triggers
    connectivity.setOnline(true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    state = container.read(syncViewModelProvider);
    expect(state.isOnline, isTrue);
    expect(syncRepo.syncCalls, 1);
    expect(state.pendingCount, 0);
  });

  test('restoreFromCloud downloads backup when online and signed in', () async {
    final connectivity = FakeConnectivityMonitor(true);
    final syncRepo = FakeSyncRepository(
      storedSession: const AuthSession(
        accessToken: 'saved-jwt',
        refreshToken: 'saved-refresh',
        userId: 'u1',
        email: 'kasir@toko.id',
      ),
    );
    final container = ProviderContainer(
      overrides: [
        connectivityMonitorProvider.overrideWithValue(connectivity),
        syncRepositoryProvider.overrideWithValue(syncRepo),
      ],
    );
    addTearDown(() async {
      await connectivity.dispose();
      container.dispose();
    });

    container.read(syncViewModelProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final ok =
        await container.read(syncViewModelProvider.notifier).restoreFromCloud();
    expect(ok, isTrue);
    expect(syncRepo.restoreCalls, 1);
    expect(
      container.read(syncViewModelProvider).statusMessage,
      contains('6 produk & 3 transaksi'),
    );
  });
}
