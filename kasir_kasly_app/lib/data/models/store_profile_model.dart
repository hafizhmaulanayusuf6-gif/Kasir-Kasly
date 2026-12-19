import 'product_model.dart';

class StoreProfileModel {
  const StoreProfileModel({
    this.storeName = 'Kasir Kasly',
    this.businessType = businessKuliner,
    this.address = '',
    this.taxRatePercent = 0,
    this.isSetupCompleted = false,
    required this.updatedAt,
  });

  static const String businessKuliner = 'Kuliner / F&B';
  static const String businessRetail = 'Toko Retail / Kelontong';
  static const String businessFashion = 'Fashion & Aksesoris';
  static const String businessJasa = 'Jasa & Lainnya';

  static const List<String> businessTypes = [
    businessKuliner,
    businessRetail,
    businessFashion,
    businessJasa,
  ];

  final String storeName;
  final String businessType;
  final String address;
  final int taxRatePercent;
  final bool isSetupCompleted;
  final DateTime updatedAt;

  List<String> get defaultCategories => defaultCategoriesFor(businessType);

  static List<String> defaultCategoriesFor(String businessType) =>
      switch (businessType) {
        businessRetail => const ['Sembako', 'Minuman', 'Kebutuhan', 'Lainnya'],
        businessFashion => const ['Atasan', 'Bawahan', 'Aksesoris', 'Lainnya'],
        businessJasa => const ['Layanan', 'Paket', 'Produk', 'Lainnya'],
        _ => const ['Makanan', 'Minuman', 'Snack'],
      };

  static List<ProductModel> sampleProductsFor(
    String businessType, {
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    return switch (businessType) {
      businessRetail => [
          ProductModel(
            id: 'sample-beras-5kg',
            name: 'Beras Premium 5kg',
            category: 'Sembako',
            sellPrice: 75000,
            costPrice: 66000,
            stock: 15,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-minyak-1l',
            name: 'Minyak Goreng 1L',
            category: 'Sembako',
            sellPrice: 18000,
            costPrice: 15500,
            stock: 24,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-air-mineral',
            name: 'Air Mineral 600ml',
            category: 'Minuman',
            sellPrice: 4000,
            costPrice: 2500,
            stock: 48,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-sabun-mandi',
            name: 'Sabun Cair 400ml',
            category: 'Kebutuhan',
            sellPrice: 24000,
            costPrice: 18500,
            stock: 18,
            updatedAt: ts,
          ),
        ],
      businessFashion => [
          ProductModel(
            id: 'sample-kaos-polos',
            name: 'Kaos Katun Combed 30s',
            category: 'Atasan',
            sellPrice: 65000,
            costPrice: 38000,
            stock: 25,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-kemeja-linen',
            name: 'Kemeja Linen Kasual',
            category: 'Atasan',
            sellPrice: 135000,
            costPrice: 82000,
            stock: 12,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-celana-chino',
            name: 'Celana Chino Slim',
            category: 'Bawahan',
            sellPrice: 145000,
            costPrice: 90000,
            stock: 10,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-totebag',
            name: 'Tote Bag Kanvas',
            category: 'Aksesoris',
            sellPrice: 45000,
            costPrice: 22000,
            stock: 20,
            updatedAt: ts,
          ),
        ],
      businessJasa => [
          ProductModel(
            id: 'sample-jasa-reguler',
            name: 'Layanan Reguler',
            category: 'Layanan',
            sellPrice: 35000,
            costPrice: 10000,
            stock: 999,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-paket-komplit',
            name: 'Paket Komplit',
            category: 'Paket',
            sellPrice: 60000,
            costPrice: 20000,
            stock: 999,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'sample-produk-pendukung',
            name: 'Produk Perawatan',
            category: 'Produk',
            sellPrice: 45000,
            costPrice: 25000,
            stock: 20,
            updatedAt: ts,
          ),
        ],
      _ => [
          ProductModel(
            id: 'seed-pisang-goreng-keju',
            name: 'Pisang Goreng Keju',
            category: 'Snack',
            sellPrice: 12000,
            costPrice: 6000,
            stock: 20,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'seed-kentang-goreng',
            name: 'Kentang Goreng',
            category: 'Snack',
            sellPrice: 15000,
            costPrice: 7000,
            stock: 23,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'seed-air-mineral-600l',
            name: 'Air Mineral 600 L',
            category: 'Minuman',
            sellPrice: 5000,
            costPrice: 2500,
            stock: 98,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'seed-matcha-latte-ice',
            name: 'Matcha Latte Ice',
            category: 'Minuman',
            sellPrice: 22000,
            costPrice: 10000,
            stock: 30,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'seed-nasi-goreng-spesial',
            name: 'Nasi Goreng Spesial',
            category: 'Makanan',
            sellPrice: 25000,
            costPrice: 12000,
            stock: 24,
            updatedAt: ts,
          ),
          ProductModel(
            id: 'seed-ayam-geprek-sambal',
            name: 'Ayam Geprek Sambal',
            category: 'Makanan',
            sellPrice: 20000,
            costPrice: 10000,
            stock: 29,
            updatedAt: ts,
          ),
        ],
    };
  }

  StoreProfileModel copyWith({
    String? storeName,
    String? businessType,
    String? address,
    int? taxRatePercent,
    bool? isSetupCompleted,
    DateTime? updatedAt,
  }) {
    return StoreProfileModel(
      storeName: storeName ?? this.storeName,
      businessType: businessType ?? this.businessType,
      address: address ?? this.address,
      taxRatePercent: taxRatePercent ?? this.taxRatePercent,
      isSetupCompleted: isSetupCompleted ?? this.isSetupCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': 'default',
        'store_name': storeName,
        'business_type': businessType,
        'address': address,
        'tax_rate_percent': taxRatePercent,
        'is_setup_completed': isSetupCompleted ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  Map<String, Object?> toSyncPayload() => {
        'store_name': storeName,
        'business_type': businessType,
        'address': address,
        'tax_rate_percent': taxRatePercent,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory StoreProfileModel.fromMap(Map<String, Object?> map) =>
      StoreProfileModel(
        storeName: (map['store_name'] as String?)?.trim().isNotEmpty == true
            ? (map['store_name']! as String).trim()
            : 'Kasir Kasly',
        businessType:
            (map['business_type'] as String?)?.trim().isNotEmpty == true
                ? (map['business_type']! as String).trim()
                : businessKuliner,
        address: (map['address'] as String?) ?? '',
        taxRatePercent:
            ((map['tax_rate_percent'] as num?)?.toInt() ?? 0).clamp(0, 100),
        isSetupCompleted: (map['is_setup_completed'] as num?) == 1 ||
            map['is_setup_completed'] == true,
        updatedAt: map['updated_at'] == null
            ? DateTime.now()
            : DateTime.parse(map['updated_at']! as String),
      );
}
