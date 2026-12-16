import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/app/router/app_router.dart';
import 'package:kasir_kasly_app/data/models/product_model.dart';
import 'package:kasir_kasly_app/data/repositories/product_repository.dart';
import 'package:kasir_kasly_app/data/repositories/transaction_repository.dart';
import 'package:kasir_kasly_app/main.dart';

import 'pos_view_model_test.dart';

void main() {
  final seedTime = DateTime(2026, 2, 21, 3, 30);

  List<ProductModel> sampleProducts() => [
        ProductModel(
          id: 'seed-pisang',
          name: 'Pisang Goreng Keju',
          category: 'Snack',
          sellPrice: 12000,
          costPrice: 6000,
          stock: 20,
          updatedAt: seedTime,
        ),
        ProductModel(
          id: 'seed-air',
          name: 'Air Mineral 600 L',
          category: 'Minuman',
          sellPrice: 5000,
          costPrice: 2500,
          stock: 98,
          updatedAt: seedTime,
        ),
      ];

  testWidgets('POS screen renders menu, adds item to cart, and completes checkout',
      (WidgetTester tester) async {
    final productRepo = FakeProductRepository(sampleProducts());
    final txRepo = FakeTransactionRepository(productRepo);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productRepositoryProvider.overrideWithValue(productRepo),
          transactionRepositoryProvider.overrideWithValue(txRepo),
        ],
        child: const KasirKaslyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kasir Kasly'), findsOneWidget);
    expect(find.text('Pisang Goreng Keju'), findsOneWidget);
    expect(find.text('Air Mineral 600 L'), findsOneWidget);

    // Tambah Pisang Goreng Keju ke keranjang
    await tester.tap(find.byKey(const Key('add_product_seed-pisang')));
    await tester.pump();

    expect(find.text('1 item di keranjang'), findsOneWidget);

    // Buka CheckoutBottomSheet lewat floating bar
    await tester.tap(find.byKey(const Key('pos_floating_checkout_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Keranjang & Checkout'), findsOneWidget);
    expect(find.text('Rp 13.200'), findsOneWidget); // 12.000 + 10% pajak

    // Bayar & Simpan
    await tester.tap(find.byKey(const Key('checkout_submit_btn')));
    await tester.pumpAndSettle();

    expect(txRepo.savedTransactions.length, 1);
    expect(find.text('1 item di keranjang'), findsNothing);
    expect(
      productRepo.snapshot.firstWhere((p) => p.id == 'seed-pisang').stock,
      19,
    );
  });

  testWidgets('Manage Products screen calculates hero stats and adds a product',
      (WidgetTester tester) async {
    final productRepo = FakeProductRepository(sampleProducts());
    final txRepo = FakeTransactionRepository(productRepo);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productRepositoryProvider.overrideWithValue(productRepo),
          transactionRepositoryProvider.overrideWithValue(txRepo),
        ],
        child: const KasirKaslyApp(initialPage: AppPage.products),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola Produk'), findsOneWidget);
    expect(find.text('Total Nilai Barang'), findsOneWidget);
    expect(find.text('Rp 730.000'), findsOneWidget); // 20*12000 + 98*5000
    expect(find.text('118 Pcs'), findsOneWidget);

    // Tambah produk baru lewat FAB
    await tester.tap(find.byKey(const Key('fab_add_product')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('product_name_field')),
      'Es Kopi Susu',
    );
    await tester.enterText(
      find.byKey(const Key('product_sell_price_field')),
      '18000',
    );
    await tester.enterText(
      find.byKey(const Key('product_cost_price_field')),
      '8000',
    );
    await tester.tap(find.byKey(const Key('product_save_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Es Kopi Susu'), findsOneWidget);
    expect(productRepo.snapshot.length, 3);
  });
}
