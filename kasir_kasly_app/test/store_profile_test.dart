import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/data/models/store_profile_model.dart';

void main() {
  test('StoreProfileModel menyediakan preset kategori & contoh produk per jenis UMKM', () {
    for (final type in StoreProfileModel.businessTypes) {
      final categories = StoreProfileModel.defaultCategoriesFor(type);
      final samples = StoreProfileModel.sampleProductsFor(
        type,
        now: DateTime(2026, 12, 19),
      );
      expect(categories, isNotEmpty, reason: 'Kategori untuk $type tidak boleh kosong');
      expect(samples, isNotEmpty, reason: 'Contoh produk untuk $type tidak boleh kosong');
      for (final sample in samples) {
        expect(categories, contains(sample.category));
      }
    }
  });

  test('StoreProfileModel serialisasi toMap/fromMap menjaga tarif pajak dan clamp 0..100', () {
    final now = DateTime(2026, 12, 19, 10, 0);
    final profile = StoreProfileModel(
      storeName: 'Warung Mbak Sari',
      businessType: StoreProfileModel.businessRetail,
      address: 'Jl. Merdeka No. 12',
      taxRatePercent: 11,
      isSetupCompleted: true,
      updatedAt: now,
    );

    final decoded = StoreProfileModel.fromMap(profile.toMap());
    expect(decoded.storeName, 'Warung Mbak Sari');
    expect(decoded.businessType, StoreProfileModel.businessRetail);
    expect(decoded.address, 'Jl. Merdeka No. 12');
    expect(decoded.taxRatePercent, 11);
    expect(decoded.isSetupCompleted, isTrue);

    final clamped = StoreProfileModel.fromMap({
      'store_name': '  ',
      'business_type': '',
      'tax_rate_percent': 150,
      'is_setup_completed': 0,
      'updated_at': now.toIso8601String(),
    });
    expect(clamped.storeName, 'Kasir Kasly');
    expect(clamped.taxRatePercent, 100);
    expect(clamped.isSetupCompleted, isFalse);
  });
}
