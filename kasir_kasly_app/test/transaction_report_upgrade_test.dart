import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/app/router/app_router.dart';
import 'package:kasir_kasly_app/data/models/transaction_model.dart';
import 'package:kasir_kasly_app/data/repositories/product_repository.dart';
import 'package:kasir_kasly_app/data/repositories/transaction_repository.dart';
import 'package:kasir_kasly_app/features/transactions/viewmodel/transaction_report_view_model.dart';
import 'package:kasir_kasly_app/main.dart';

import 'pos_view_model_test.dart';

TransactionModel _makeTx({
  required String uuid,
  required String receiptCode,
  required String customerName,
  required PaymentMethod paymentMethod,
  required int total,
  required DateTime createdAt,
  String syncStatus = 'pending',
  int discount = 0,
}) {
  final tax = (total * 0.1).round();
  final subtotal = total - tax + discount;
  return TransactionModel(
    clientUuid: uuid,
    receiptCode: receiptCode,
    customerName: customerName,
    paymentMethod: paymentMethod,
    subtotal: subtotal,
    discount: discount,
    tax: tax,
    total: total,
    totalCogs: (total * 0.5).round(),
    grossProfit: (total * 0.5).round(),
    netProfit: (total * 0.5).round() - discount - tax,
    createdAt: createdAt,
    syncStatus: syncStatus,
    items: [
      TransactionItemModel(
        id: 'item-$uuid',
        transactionUuid: uuid,
        productId: 'p1',
        productNameSnapshot: 'Es Kopi Susu',
        qty: 2,
        unitSellPrice: subtotal ~/ 2,
        unitCostPrice: subtotal ~/ 4,
      ),
    ],
  );
}

void main() {
  test('ViewModel search, payment/sync filter, sort, and resetFilters work',
      () async {
    final productRepo = FakeProductRepository([]);
    final txRepo = FakeTransactionRepository(productRepo);

    txRepo.savedTransactions.addAll([
      _makeTx(
        uuid: 't1',
        receiptCode: '#TRX101',
        customerName: 'Budi Santoso',
        paymentMethod: PaymentMethod.cash,
        total: 50000,
        createdAt: DateTime(2026, 12, 19, 9, 0),
        syncStatus: 'synced',
      ),
      _makeTx(
        uuid: 't2',
        receiptCode: '#TRX102',
        customerName: 'Siti Rahma',
        paymentMethod: PaymentMethod.ewallet,
        total: 120000,
        createdAt: DateTime(2026, 12, 19, 10, 0),
        syncStatus: 'pending',
      ),
      _makeTx(
        uuid: 't3',
        receiptCode: '#TRX103',
        customerName: 'Andi Pratama',
        paymentMethod: PaymentMethod.cash,
        total: 25000,
        createdAt: DateTime(2026, 12, 19, 11, 0),
        syncStatus: 'pending',
      ),
    ]);

    final container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(productRepo),
        transactionRepositoryProvider.overrideWithValue(txRepo),
      ],
    );
    addTearDown(container.dispose);

    final vm = container.read(transactionReportViewModelProvider.notifier);
    await vm.loadReport();
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t3', 't2', 't1'],
    );

    // Search by receipt code
    vm.updateSearchQuery('TRX102', debounce: Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t2'],
    );

    // Reset and search by customer name (case-insensitive)
    await vm.resetFilters();
    vm.updateSearchQuery('budi', debounce: Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t1'],
    );

    // Filter payment CASH + sync pending
    await vm.resetFilters();
    await vm.setPaymentFilter(PaymentMethod.cash);
    await vm.setSyncFilter('pending');
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t3'],
    );

    // Sort highest & lowest total
    await vm.resetFilters();
    await vm.setSortOrder(TransactionSortOrder.highestTotal);
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t2', 't1', 't3'],
    );
    await vm.setSortOrder(TransactionSortOrder.lowestTotal);
    expect(
      container
          .read(transactionReportViewModelProvider)
          .transactions
          .map((e) => e.clientUuid),
      ['t3', 't1', 't2'],
    );
  });

  testWidgets(
    'mobile (390x844) supports sticky toolbar, accordion expand, detail sheet, empty search reset & infinite scroll',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      for (var i = 1; i <= 30; i++) {
        txRepo.savedTransactions.add(
          _makeTx(
            uuid: 'tx-$i',
            receiptCode: '#TRX${1000 + i}',
            customerName: i == 30 ? 'Siti Rahma' : 'Pelanggan $i',
            paymentMethod: i.isEven ? PaymentMethod.ewallet : PaymentMethod.cash,
            total: i * 10000,
            createdAt: DateTime(2026, 12, 19, 8, i),
            syncStatus: i == 30 ? 'synced' : 'pending',
            discount: i == 30 ? 5000 : 0,
          ),
        );
      }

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

      // Initial batch loads 25 of 30
      expect(find.byKey(const Key('tx_smart_table')), findsNothing);
      expect(find.text('Siti Rahma'), findsOneWidget);
      expect(find.text('SR'), findsOneWidget);

      // Accordion expand inline on top card (tx-30) -> open full receipt sheet
      await tester.tap(find.byKey(const Key('tx_card_tx-30')));
      await tester.pumpAndSettle();
      expect(find.text('Diskon'), findsOneWidget);
      expect(find.text('Lihat Struk Lengkap'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tx_detail_btn_tx-30')));
      await tester.pumpAndSettle();
      expect(find.text('Item Dibeli'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup detail transaksi'));
      await tester.pumpAndSettle();

      // Scroll down to trigger infinite scroll and load remaining 5 items
      final scrollable = find.byType(CustomScrollView);
      await tester.drag(scrollable, const Offset(0, -4000));
      await tester.pumpAndSettle();
      await tester.drag(scrollable, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 30 dari 30 transaksi'), findsOneWidget);

      // Scroll back to top and search non-existent keyword -> empty state + Reset Filter
      await tester.drag(scrollable, const Offset(0, 8000));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('tx_search_field')),
        'tidak-ada-xyz',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada transaksi yang cocok'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tx_empty_reset_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Siti Rahma'), findsOneWidget);
    },
  );

  testWidgets(
    'tablet (768x1024) renders borderless Smart Table without overflow and opens detail sheet on row tap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final productRepo = FakeProductRepository([]);
      final txRepo = FakeTransactionRepository(productRepo);
      txRepo.savedTransactions.add(
        _makeTx(
          uuid: 'tab-1',
          receiptCode: '#TRX9001',
          customerName: 'Dewi Lestari',
          paymentMethod: PaymentMethod.ewallet,
          total: 88000,
          createdAt: DateTime(2026, 12, 19, 13, 15),
          syncStatus: 'synced',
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

      expect(find.byKey(const Key('tx_smart_table')), findsOneWidget);
      expect(find.text('PELANGGAN'), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tx_row_tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Item Dibeli'), findsOneWidget);
    },
  );
}
