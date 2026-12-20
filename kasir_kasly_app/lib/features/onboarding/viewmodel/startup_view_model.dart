import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_formatter.dart';
import '../../../data/models/store_profile_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/store_profile_repository.dart';
import '../../../data/repositories/sync_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../finance/viewmodel/finance_report_view_model.dart';
import '../../pos/viewmodel/pos_view_model.dart';
import '../../products/viewmodel/product_view_model.dart';
import '../../sync/viewmodel/sync_view_model.dart';
import '../../transactions/viewmodel/transaction_report_view_model.dart';

enum StartupStage { loading, welcome, setupStore, ready }

class StartupState {
  StartupState({
    this.stage = StartupStage.loading,
    StoreProfileModel? profile,
    this.isBusy = false,
    this.infoMessage,
    this.errorMessage,
  }) : profile = profile ??
            StoreProfileModel(
              updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
            );

  final StartupStage stage;
  final StoreProfileModel profile;
  final bool isBusy;
  final String? infoMessage;
  final String? errorMessage;

  StartupState copyWith({
    StartupStage? stage,
    StoreProfileModel? profile,
    bool? isBusy,
    String? infoMessage,
    bool clearInfo = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StartupState(
      stage: stage ?? this.stage,
      profile: profile ?? this.profile,
      isBusy: isBusy ?? this.isBusy,
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class StartupViewModel extends Notifier<StartupState> {
  @override
  StartupState build() {
    return StartupState();
  }

  StoreProfileRepository get _profileRepo =>
      ref.read(storeProfileRepositoryProvider);
  ProductRepository get _productRepo => ref.read(productRepositoryProvider);
  SyncRepository get _syncRepo => ref.read(syncRepositoryProvider);

  Future<void> bootstrap({
    Duration minSplashDuration = const Duration(milliseconds: 550),
  }) async {
    if (state.stage != StartupStage.loading) return;
    final results = await Future.wait<Object?>([
      _profileRepo.getProfile(),
      if (minSplashDuration > Duration.zero)
        Future<void>.delayed(minSplashDuration),
    ]);
    final saved = results.first as StoreProfileModel?;
    if (saved != null && saved.isSetupCompleted) {
      state = state.copyWith(
        stage: StartupStage.ready,
        profile: saved,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        stage: StartupStage.welcome,
        profile: saved ?? state.profile,
        clearError: true,
      );
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  void continueOffline() {
    state = state.copyWith(
      stage: StartupStage.setupStore,
      clearError: true,
      clearInfo: true,
    );
  }

  Future<bool> signInAndContinue({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Email dan kata sandi wajib diisi.',
        clearInfo: true,
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      await _syncRepo.signIn(email: trimmedEmail, password: password);
      ref.invalidate(syncViewModelProvider);

      // Restore existing store profile & catalog for returning UMKM owners.
      // Never swallow network/server errors: silently falling through to
      // StoreSetupScreen would trick an existing owner into recreating (and
      // overwriting) their cloud store profile.
      final RestoreResult restored;
      try {
        restored = await _syncRepo.restoreFromCloud();
      } catch (e) {
        state = state.copyWith(
          isBusy: false,
          errorMessage:
              'Login berhasil, tetapi gagal memuat profil toko dari cloud: ${friendlyErrorMessage(e)}',
        );
        return false;
      }

      final restoredProfile = restored.restoredProfile;
      if (restoredProfile != null) {
        final completed = restoredProfile.copyWith(isSetupCompleted: true);
        state = state.copyWith(
          stage: StartupStage.ready,
          profile: completed,
          isBusy: false,
        );
        _refreshBusinessProviders();
      } else {
        state = state.copyWith(
          stage: StartupStage.setupStore,
          isBusy: false,
        );
      }
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: friendlyErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> signUpAndContinue({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = state.copyWith(
        errorMessage: 'Masukkan alamat email yang valid.',
        clearInfo: true,
      );
      return false;
    }
    if (password.length < 6) {
      state = state.copyWith(
        errorMessage: 'Kata sandi minimal 6 karakter.',
        clearInfo: true,
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      final result = await _syncRepo.signUp(
        email: trimmedEmail,
        password: password,
      );
      if (result.requiresEmailConfirmation) {
        state = state.copyWith(
          isBusy: false,
          infoMessage:
              'Pendaftaran berhasil! Cek email Anda untuk konfirmasi, lalu masuk lewat tab Masuk.',
        );
        return true;
      }
      ref.invalidate(syncViewModelProvider);
      state = state.copyWith(
        stage: StartupStage.setupStore,
        isBusy: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: friendlyErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> completeStoreSetup({
    required String storeName,
    required String businessType,
    required String address,
    required int taxRatePercent,
    required bool loadSampleProducts,
  }) async {
    final trimmedName = storeName.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(errorMessage: 'Nama toko wajib diisi.');
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final profile = StoreProfileModel(
        storeName: trimmedName,
        businessType: businessType,
        address: address.trim(),
        taxRatePercent: taxRatePercent.clamp(0, 100),
        isSetupCompleted: true,
        updatedAt: DateTime.now(),
      );
      await _profileRepo.saveProfile(profile);

      if (loadSampleProducts) {
        final samples = StoreProfileModel.sampleProductsFor(businessType);
        await _productRepo.seedSampleProducts(samples);
      }

      state = state.copyWith(
        stage: StartupStage.ready,
        profile: profile,
        isBusy: false,
      );
      _refreshBusinessProviders();
      unawaited(ref.read(syncViewModelProvider.notifier).triggerBackgroundSync());
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Gagal menyimpan profil toko: $e',
      );
      return false;
    }
  }

  Future<bool> updateStoreProfile({
    required String storeName,
    required String businessType,
    required String address,
    required int taxRatePercent,
  }) async {
    final trimmedName = storeName.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(errorMessage: 'Nama toko wajib diisi.');
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final updated = state.profile.copyWith(
        storeName: trimmedName,
        businessType: businessType,
        address: address.trim(),
        taxRatePercent: taxRatePercent.clamp(0, 100),
        isSetupCompleted: true,
        updatedAt: DateTime.now(),
      );
      await _profileRepo.saveProfile(updated);
      state = state.copyWith(profile: updated, isBusy: false);
      ref.invalidate(pendingOutboxCountProvider);
      unawaited(ref.read(syncViewModelProvider.notifier).triggerBackgroundSync());
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Gagal memperbarui profil toko: $e',
      );
      return false;
    }
  }

  Future<void> reloadProfile() async {
    final saved = await _profileRepo.getProfile();
    if (saved != null) {
      state = state.copyWith(profile: saved);
    }
  }

  void applyRestoredProfile(StoreProfileModel profile) {
    state = state.copyWith(
      profile: profile.copyWith(isSetupCompleted: true),
    );
  }

  void resetToWelcome() {
    state = StartupState(stage: StartupStage.welcome);
    _refreshBusinessProviders();
  }

  void _refreshBusinessProviders() {
    ref.invalidate(posViewModelProvider);
    ref.invalidate(productViewModelProvider);
    ref.invalidate(transactionReportViewModelProvider);
    ref.invalidate(financeReportViewModelProvider);
    ref.invalidate(pendingOutboxCountProvider);
  }
}

final startupViewModelProvider =
    NotifierProvider<StartupViewModel, StartupState>(StartupViewModel.new);

