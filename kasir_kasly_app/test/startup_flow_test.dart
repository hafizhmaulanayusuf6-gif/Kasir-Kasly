import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/app/router/app_router.dart';
import 'package:kasir_kasly_app/core/network/connectivity_monitor.dart';
import 'package:kasir_kasly_app/data/models/product_model.dart';
import 'package:kasir_kasly_app/data/models/store_profile_model.dart';
import 'package:kasir_kasly_app/data/repositories/product_repository.dart';
import 'package:kasir_kasly_app/data/repositories/store_profile_repository.dart';
import 'package:kasir_kasly_app/data/repositories/sync_repository.dart';
import 'package:kasir_kasly_app/data/repositories/transaction_repository.dart';
import 'package:kasir_kasly_app/main.dart';

import 'pos_view_model_test.dart';
import 'sync_view_model_test.dart';

class FakeStoreProfileRepository implements StoreProfileRepository {
  FakeStoreProfileRepository([this._profile]);

  StoreProfileModel? _profile;

  StoreProfileModel? get current => _profile;

  @override
  Future<StoreProfileModel?> getProfile() async => _profile;

  @override
  Future<void> saveProfile(StoreProfileModel profile) async {
    _profile = profile;
  }
}

void main() {
  testWidgets(
    'fresh install shows WelcomeAuth -> offline mode -> StoreSetup -> POS with optional sample products',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository();
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = FakeSyncRepository();
      final connectivity = FakeConnectivityMonitor(false);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Fresh install lands on WelcomeAuthScreen
      expect(find.text('Selamat Datang di Kasir Kasly'), findsOneWidget);

      // 2. Tap "Mulai Mode Offline Tanpa Akun"
      final offlineBtn = find.byKey(const Key('welcome_offline_btn'));
      await tester.ensureVisible(offlineBtn);
      await tester.tap(offlineBtn);
      await tester.pumpAndSettle();

      // 3. StoreSetupScreen appears
      expect(find.text('Siapkan Profil Toko Anda'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('setup_store_name_field')),
        'Warung Berkah',
      );
      await tester.tap(
        find.byKey(const Key('business_type_Toko Retail / Kelontong')),
      );
      await tester.tap(find.byKey(const Key('tax_preset_11')));
      await tester.pump();

      final sampleSwitch = find.byKey(const Key('setup_sample_products_switch'));
      await tester.ensureVisible(sampleSwitch);
      await tester.tap(sampleSwitch);
      await tester.pump();

      final submitBtn = find.byKey(const Key('setup_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // 4. Profile saved, retail sample products seeded, and lands on POS
      expect(profileRepo.current?.storeName, 'Warung Berkah');
      expect(
        profileRepo.current?.businessType,
        StoreProfileModel.businessRetail,
      );
      expect(profileRepo.current?.taxRatePercent, 11);
      expect(profileRepo.current?.isSetupCompleted, isTrue);
      expect(productRepo.snapshot.length, 4);
      expect(find.text('Beras Premium 5kg'), findsOneWidget);
    },
  );

  testWidgets(
    'returning user skips Welcome and goes straight from Splash to POS',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository(
        StoreProfileModel(
          storeName: 'Kedai Kopi Pagi',
          businessType: StoreProfileModel.businessKuliner,
          taxRatePercent: 10,
          isSetupCompleted: true,
          updatedAt: DateTime(2026, 12, 19),
        ),
      );
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = FakeSyncRepository();
      final connectivity = FakeConnectivityMonitor(false);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat Datang di Kasir Kasly'), findsNothing);
      expect(find.byKey(const Key('pos_search_field')), findsOneWidget);
    },
  );

  testWidgets(
    'returning cloud account sign-in restores store profile and skips StoreSetup',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository();
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = _RestoringSyncRepository();
      final connectivity = FakeConnectivityMonitor(true);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('welcome_email_field')),
        'owner@butik.id',
      );
      await tester.enterText(
        find.byKey(const Key('welcome_password_field')),
        'rahasia123',
      );
      await tester.tap(find.byKey(const Key('welcome_auth_submit_btn')));
      await tester.pumpAndSettle();

      // Restored profile directly opens POS without forcing StoreSetup again
      expect(find.byKey(const Key('pos_search_field')), findsOneWidget);
      expect(find.text('Butik Nusantara'), findsOneWidget);
    },
  );

  testWidgets(
    'POS applies custom tax rate (0% -> 11%) updated from Drawer StoreSettingsSheet',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository(
        StoreProfileModel(
          storeName: 'Toko Sinar',
          businessType: StoreProfileModel.businessRetail,
          taxRatePercent: 0,
          isSetupCompleted: true,
          updatedAt: DateTime(2026, 12, 19),
        ),
      );
      final productRepo = FakeProductRepository([
        ProductModel(
          id: 'p-beras',
          name: 'Beras 5kg',
          category: 'Sembako',
          sellPrice: 100000,
          costPrice: 80000,
          stock: 10,
          updatedAt: DateTime(2026, 12, 19),
        ),
      ]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = FakeSyncRepository();
      final connectivity = FakeConnectivityMonitor(false);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      // Store name appears in POS header & 0% tax applied at checkout
      expect(find.text('Toko Sinar'), findsOneWidget);
      await tester.tap(find.byKey(const Key('add_product_p-beras')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pos_floating_checkout_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Pajak (0%)'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup keranjang'));
      await tester.pumpAndSettle();

      // Open Drawer -> StoreSettingsSheet -> change store name & tax to 11%
      await tester.tap(find.byTooltip('Buka menu navigasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('drawer_store_settings_tile')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('settings_store_name_field')),
        'Toko Sinar Jaya',
      );
      await tester.enterText(
        find.byKey(const Key('settings_tax_field')),
        '11',
      );
      await tester.tap(find.byKey(const Key('settings_save_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Toko Sinar Jaya'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pos_cart_button')));
      await tester.pumpAndSettle();
      expect(find.text('Pajak (11%)'), findsOneWidget);
      expect(find.text('Rp 111.000'), findsOneWidget);
    },
  );

  testWidgets(
    'ProductFormSheet allows custom UMKM category and shows it in filter bar',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository(
        StoreProfileModel(
          storeName: 'Toko Gadget',
          businessType: StoreProfileModel.businessRetail,
          taxRatePercent: 0,
          isSetupCompleted: true,
          updatedAt: DateTime(2026, 12, 19),
        ),
      );
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = FakeSyncRepository();
      final connectivity = FakeConnectivityMonitor(false);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(
            initialPage: AppPage.products,
            minSplashDuration: Duration.zero,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('fab_add_product')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('product_name_field')),
        'Kabel USB-C 2m',
      );
      await tester.tap(find.byKey(const Key('product_custom_category_chip')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('product_custom_category_field')),
        'Elektronik',
      );
      await tester.enterText(
        find.byKey(const Key('product_sell_price_field')),
        '35000',
      );
      await tester.enterText(
        find.byKey(const Key('product_cost_price_field')),
        '18000',
      );
      final saveBtn = find.byKey(const Key('product_save_btn'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(productRepo.snapshot.single.category, 'Elektronik');
      expect(find.text('Kabel USB-C 2m'), findsOneWidget);
    },
  );

  testWidgets(
    'signed-in StoreSetup automatically triggers cloud backup in background',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository();
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = FakeSyncRepository();
      final connectivity = FakeConnectivityMonitor(true);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      // Sign in as account with no store profile on cloud yet -> StoreSetup
      await tester.enterText(
        find.byKey(const Key('welcome_email_field')),
        'baru@warung.id',
      );
      await tester.enterText(
        find.byKey(const Key('welcome_password_field')),
        'rahasia123',
      );
      await tester.tap(find.byKey(const Key('welcome_auth_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Siapkan Profil Toko Anda'), findsOneWidget);
      expect(syncRepo.syncCalls, 0);

      await tester.enterText(
        find.byKey(const Key('setup_store_name_field')),
        'Warung Cloud Baru',
      );
      final submitBtn = find.byKey(const Key('setup_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Profile saved locally, POS opens, and background cloud sync fired
      expect(find.byKey(const Key('pos_search_field')), findsOneWidget);
      expect(profileRepo.current?.storeName, 'Warung Cloud Baru');
      expect(syncRepo.syncCalls, greaterThanOrEqualTo(1));
    },
  );

  testWidgets(
    'cloud restore failure on login stays on WelcomeAuth instead of forcing StoreSetup',
    (WidgetTester tester) async {
      final profileRepo = FakeStoreProfileRepository();
      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      final syncRepo = _FailingRestoreSyncRepository();
      final connectivity = FakeConnectivityMonitor(true);
      addTearDown(connectivity.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProfileRepositoryProvider.overrideWithValue(profileRepo),
            productRepositoryProvider.overrideWithValue(productRepo),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            connectivityMonitorProvider.overrideWithValue(connectivity),
          ],
          child: const KasirKaslyApp(minSplashDuration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('welcome_email_field')),
        'owner@butik.id',
      );
      await tester.enterText(
        find.byKey(const Key('welcome_password_field')),
        'rahasia123',
      );
      await tester.tap(find.byKey(const Key('welcome_auth_submit_btn')));
      await tester.pumpAndSettle();

      // Must NOT jump to StoreSetup when cloud restore failed
      expect(find.text('Siapkan Profil Toko Anda'), findsNothing);
      expect(find.text('Selamat Datang di Kasir Kasly'), findsOneWidget);
      expect(
        find.textContaining('gagal memuat profil toko dari cloud'),
        findsOneWidget,
      );
    },
  );
}

class _RestoringSyncRepository extends FakeSyncRepository {
  @override
  Future<RestoreResult> restoreFromCloud() async {
    restoreCalls++;
    return RestoreResult(
      restoredProfile: StoreProfileModel(
        storeName: 'Butik Nusantara',
        businessType: StoreProfileModel.businessFashion,
        taxRatePercent: 0,
        isSetupCompleted: true,
        updatedAt: DateTime(2026, 12, 19),
      ),
      restoredProducts: 4,
      restoredTransactions: 2,
    );
  }
}

class _FailingRestoreSyncRepository extends FakeSyncRepository {
  @override
  Future<RestoreResult> restoreFromCloud() async {
    restoreCalls++;
    throw StateError('Koneksi internet bermasalah. Coba lagi.');
  }
}

