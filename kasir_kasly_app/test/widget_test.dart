import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/app/router/app_router.dart';
import 'package:kasir_kasly_app/data/models/product_model.dart';
import 'package:kasir_kasly_app/data/models/transaction_model.dart';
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
        child: const KasirKaslyApp(skipStartupFlow: true),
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

    // Uji validasi uang kurang menonaktifkan tombol Bayar & Simpan
    await tester.enterText(
      find.byKey(const Key('checkout_cash_received_field')),
      '10000',
    );
    await tester.pump();
    expect(find.text('Uang kurang'), findsOneWidget);
    expect(find.text('Rp 3.200'), findsOneWidget);
    final disabledBtn = tester.widget<ElevatedButton>(
      find.byKey(const Key('checkout_submit_btn')),
    );
    expect(disabledBtn.onPressed, isNull);

    // Pilih chip cepat Rp 50.000 -> Kembalian Rp 36.800 & tombol aktif kembali
    final chip50k = find.byKey(const Key('cash_preset_50000'));
    await tester.ensureVisible(chip50k);
    await tester.tap(chip50k);
    await tester.pump();
    expect(find.text('Kembalian'), findsOneWidget);
    expect(find.text('Rp 36.800'), findsOneWidget);

    // Bayar & Simpan
    final submitBtn = find.byKey(const Key('checkout_submit_btn'));
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(txRepo.savedTransactions.length, 1);
    expect(find.textContaining('Kembalian Rp 36.800'), findsOneWidget);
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
        child: const KasirKaslyApp(
          initialPage: AppPage.products,
          skipStartupFlow: true,
        ),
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

  testWidgets(
      'Transaction Report screen shows KPI, receipt card, detail sheet, and empty state',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final productRepo = FakeProductRepository(sampleProducts());
    final txRepo = FakeTransactionRepository(productRepo);
    await txRepo.checkoutAtomic(
      TransactionModel(
        clientUuid: 'tx-1',
        receiptCode: '#TRX17716195',
        customerName: 'Sean',
        paymentMethod: PaymentMethod.cash,
        subtotal: 24000,
        discount: 2000,
        tax: 2200,
        total: 24200,
        totalCogs: 12000,
        grossProfit: 12200,
        netProfit: 8000,
        createdAt: DateTime(2026, 2, 21, 3, 31),
        items: const [
          TransactionItemModel(
            id: 'item-1',
            transactionUuid: 'tx-1',
            productId: 'seed-pisang',
            productNameSnapshot: 'Pisang Goreng Keju',
            qty: 2,
            unitSellPrice: 12000,
            unitCostPrice: 6000,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productRepositoryProvider.overrideWithValue(productRepo),
          transactionRepositoryProvider.overrideWithValue(txRepo),
        ],
        child: const KasirKaslyApp(
          initialPage: AppPage.transactions,
          skipStartupFlow: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan Transaksi'), findsOneWidget);
    expect(find.text('#TRX17716195'), findsOneWidget);
    final cardFinder = find.byKey(const Key('tx_card_tx-1'));
    expect(
      find.descendant(of: cardFinder, matching: find.text('CASH')),
      findsOneWidget,
    );
    expect(find.text('Sean'), findsOneWidget);
    expect(
      find.descendant(of: cardFinder, matching: find.text('Pending')),
      findsOneWidget,
    );

    // Ketuk kartu untuk expand inline lalu buka Bottom Sheet via tombol Lihat Struk Lengkap
    await tester.tap(find.byKey(const Key('tx_card_tx-1')));
    await tester.pumpAndSettle();
    expect(find.text('Lihat Struk Lengkap'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tx_detail_btn_tx-1')));
    await tester.pumpAndSettle();
    expect(find.text('Item Dibeli'), findsOneWidget);
    expect(find.text('Pisang Goreng Keju'), findsWidgets);

    // Tutup sheet & ganti ke periode Hari Ini (kosong karena transaksi di Feb 2026)
    await tester.tap(find.byTooltip('Tutup detail transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('period_chip_today')));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets('Finance Report screen renders P&L card and key metrics',
      (WidgetTester tester) async {
    final productRepo = FakeProductRepository(sampleProducts());
    final txRepo = FakeTransactionRepository(productRepo);
    await txRepo.checkoutAtomic(
      TransactionModel(
        clientUuid: 'tx-pnl-1',
        receiptCode: '#TRX999',
        customerName: 'Pelanggan Umum',
        paymentMethod: PaymentMethod.ewallet,
        subtotal: 24000,
        discount: 2000,
        tax: 2200,
        total: 24200,
        totalCogs: 12000,
        grossProfit: 12200,
        netProfit: 8000,
        createdAt: DateTime(2026, 2, 21, 10, 0),
        items: const [
          TransactionItemModel(
            id: 'item-pnl-1',
            transactionUuid: 'tx-pnl-1',
            productId: 'seed-pisang',
            productNameSnapshot: 'Pisang Goreng Keju',
            qty: 2,
            unitSellPrice: 12000,
            unitCostPrice: 6000,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productRepositoryProvider.overrideWithValue(productRepo),
          transactionRepositoryProvider.overrideWithValue(txRepo),
        ],
        child: const KasirKaslyApp(
          initialPage: AppPage.finance,
          skipStartupFlow: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan Keuangan'), findsOneWidget);
    expect(find.text('Laporan Keuangan (P&L)'), findsOneWidget);
    expect(find.text('Rp 24.200'), findsWidgets); // Pendapatan & Rata-rata
    expect(find.text('-Rp 12.000'), findsOneWidget); // HPP
    expect(find.text('Rp 12.200'), findsOneWidget); // Laba Kotor
    expect(find.text('-Rp 4.200'), findsOneWidget); // Diskon + Pajak
    expect(find.text('Rp 8.000'), findsOneWidget); // LABA BERSIH
    expect(find.text('Metrik Penting'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ringkasan'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Ringkasan'), findsOneWidget);
  });
}
