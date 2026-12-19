import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/connectivity_monitor.dart';
import '../../../core/utils/error_formatter.dart';
import '../../../data/remote/auth_remote_source.dart';
import '../../../data/repositories/sync_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../finance/viewmodel/finance_report_view_model.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';
import '../../pos/viewmodel/pos_view_model.dart';
import '../../products/viewmodel/product_view_model.dart';
import '../../transactions/viewmodel/transaction_report_view_model.dart';

class SyncState {
  const SyncState({
    this.isOnline = false,
    this.session,
    this.pendingCount = 0,
    this.isSyncing = false,
    this.isRestoring = false,
    this.isSigningIn = false,
    this.lastSyncedAt,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isOnline;
  final AuthSession? session;
  final int pendingCount;
  final bool isSyncing;
  final bool isRestoring;
  final bool isSigningIn;
  final DateTime? lastSyncedAt;
  final String? statusMessage;
  final String? errorMessage;

  bool get isSignedIn => session != null;

  SyncState copyWith({
    bool? isOnline,
    AuthSession? session,
    bool clearSession = false,
    int? pendingCount,
    bool? isSyncing,
    bool? isRestoring,
    bool? isSigningIn,
    DateTime? lastSyncedAt,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SyncState(
      isOnline: isOnline ?? this.isOnline,
      session: clearSession ? null : (session ?? this.session),
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
      isRestoring: isRestoring ?? this.isRestoring,
      isSigningIn: isSigningIn ?? this.isSigningIn,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SyncViewModel extends Notifier<SyncState> {
  StreamSubscription<bool>? _connectivitySub;

  @override
  SyncState build() {
    ref.onDispose(() => _connectivitySub?.cancel());
    Future.microtask(_initialize);
    return const SyncState();
  }

  SyncRepository get _repo => ref.read(syncRepositoryProvider);
  ConnectivityMonitor get _connectivity =>
      ref.read(connectivityMonitorProvider);

  Future<void> _initialize() async {
    try {
      final online = await _connectivity.isOnline();
      final session = await _repo.getStoredSession();
      final pending = await _repo.getPendingOutboxCount();
      state = state.copyWith(
        isOnline: online,
        session: session,
        pendingCount: pending,
      );

      _connectivitySub?.cancel();
      _connectivitySub = _connectivity.onStatusChanged.listen((nowOnline) {
        state = state.copyWith(isOnline: nowOnline);
        if (nowOnline && state.isSignedIn && state.pendingCount > 0) {
          syncNow(manualTrigger: false);
        }
      });

      if (online && session != null && pending > 0) {
        await syncNow(manualTrigger: false);
      }
    } catch (_) {
      // Never block offline app startup on connectivity/storage init errors.
    }
  }

  Future<void> refreshPendingCount() async {
    final pending = await _repo.getPendingOutboxCount();
    state = state.copyWith(pendingCount: pending);
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = state.copyWith(errorMessage: 'Email dan kata sandi wajib diisi.');
      return false;
    }

    state = state.copyWith(
      isSigningIn: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final session = await _repo.signIn(email: email, password: password);
      final pending = await _repo.getPendingOutboxCount();
      state = state.copyWith(
        session: session,
        pendingCount: pending,
        isSigningIn: false,
        statusMessage: 'Masuk sebagai ${session.email}',
      );
      if (state.isOnline && pending > 0) {
        await syncNow(manualTrigger: false);
      }
      return true;
    } catch (e) {
      state = state.copyWith(
        isSigningIn: false,
        errorMessage: friendlyErrorMessage(e),
      );
      return false;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = state.copyWith(
      clearSession: true,
      statusMessage: 'Keluar dari akun cloud. Mode offline tetap aktif.',
      clearError: true,
    );
  }

  Future<void> switchAccountAndReset() async {
    await _repo.signOut();
    await _repo.clearLocalDataForAccountSwitch();
    state = state.copyWith(
      clearSession: true,
      pendingCount: 0,
      clearStatus: true,
      clearError: true,
    );
    ref.read(startupViewModelProvider.notifier).resetToWelcome();
  }

  Future<bool> syncNow({bool manualTrigger = true, DateTime? now}) async {
    if (state.isSyncing) return false;

    final online = await _connectivity.isOnline();
    state = state.copyWith(isOnline: online);
    if (!online) {
      if (manualTrigger) {
        state = state.copyWith(
          errorMessage: 'Perangkat sedang offline. Data aman di SQLite lokal.',
        );
      }
      return false;
    }

    if (!state.isSignedIn) {
      if (manualTrigger) {
        state = state.copyWith(
          errorMessage: 'Login akun Supabase dulu untuk backup ke cloud.',
        );
      }
      return false;
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final result = await _repo.syncPendingOutbox(
        manualTrigger: manualTrigger,
        now: now,
      );
      state = state.copyWith(
        isSyncing: false,
        pendingCount: result.remainingPending,
        lastSyncedAt: now ?? DateTime.now(),
        statusMessage: result.totalProcessed > 0
            ? 'Backup selesai (${result.syncedTransactions} transaksi, ${result.syncedProducts} produk).'
            : 'Semua data lokal sudah tersinkronisasi.',
      );
      ref.invalidate(pendingOutboxCountProvider);
      ref.invalidate(transactionReportViewModelProvider);
      return true;
    } catch (e) {
      final pending = await _repo.getPendingOutboxCount();
      state = state.copyWith(
        isSyncing: false,
        pendingCount: pending,
        errorMessage: 'Sync tertunda: ${friendlyErrorMessage(e)}',
      );
      ref.invalidate(pendingOutboxCountProvider);
      return false;
    }
  }

  Future<bool> restoreFromCloud() async {
    if (state.isRestoring) return false;

    final online = await _connectivity.isOnline();
    state = state.copyWith(isOnline: online);
    if (!online) {
      state = state.copyWith(
        errorMessage: 'Butuh koneksi internet untuk memulihkan data cloud.',
      );
      return false;
    }
    if (!state.isSignedIn) {
      state = state.copyWith(
        errorMessage: 'Login akun Supabase dulu untuk memulihkan data cloud.',
      );
      return false;
    }

    state = state.copyWith(isRestoring: true, clearError: true);
    try {
      final result = await _repo.restoreFromCloud();
      if (result.restoredProfile != null) {
        ref
            .read(startupViewModelProvider.notifier)
            .applyRestoredProfile(result.restoredProfile!);
      }
      state = state.copyWith(
        isRestoring: false,
        statusMessage:
            'Dipulihkan: ${result.restoredProducts} produk & ${result.restoredTransactions} transaksi.',
      );
      ref.invalidate(posViewModelProvider);
      ref.invalidate(productViewModelProvider);
      ref.invalidate(transactionReportViewModelProvider);
      ref.invalidate(financeReportViewModelProvider);
      ref.invalidate(pendingOutboxCountProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isRestoring: false,
        errorMessage: 'Gagal pulihkan: ${friendlyErrorMessage(e)}',
      );
      return false;
    }
  }
}

final syncViewModelProvider =
    NotifierProvider<SyncViewModel, SyncState>(SyncViewModel.new);
