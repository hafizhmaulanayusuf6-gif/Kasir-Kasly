import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/data/models/product_model.dart';
import 'package:kasir_kasly_app/data/models/transaction_model.dart';
import 'package:kasir_kasly_app/data/repositories/product_repository.dart';
import 'package:kasir_kasly_app/data/repositories/transaction_repository.dart';
import 'package:kasir_kasly_app/features/finance/viewmodel/finance_report_view_model.dart';
import 'package:kasir_kasly_app/features/pos/viewmodel/pos_view_model.dart';
import 'package:kasir_kasly_app/features/products/viewmodel/product_view_model.dart';
import 'package:kasir_kasly_app/features/transactions/viewmodel/transaction_report_view_model.dart';

import 'pos_view_model_test.dart';

void main() {
  late FakeProductRepository productRepo;
  late FakeTransactionRepository txRepo;
  late ProviderContainer container;

  // Wednesday 2026-12-16 14:00 local time
  final referenceNow = DateTime(2026, 12, 16, 14, 0);

  ProductModel makeProduct({
    required String id,
    required String name,
    required int sellPrice,
    required int costPrice,
    int stock = 50,
  }) =>
      ProductModel(
        id: id,
        name: name,
        category: 'Makanan',
        sellPrice: sellPrice,
        costPrice: costPrice,
        stock: stock,
        updatedAt: referenceNow,
      );

  setUp(() {
    productRepo = FakeProductRepository([
      makeProduct(
        id: 'p1',
        name: 'Nasi Goreng Spesial',
        sellPrice: 25000,
        costPrice: 12000,
      ),
      makeProduct(
        id: 'p2',
        name: 'Matcha Latte Ice',
        sellPrice: 22000,
        costPrice: 10000,
      ),
    ]);
    txRepo = FakeTransactionRepository(productRepo);
    container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(productRepo),
        transactionRepositoryProvider.overrideWithValue(txRepo),
      ],
    );
  });

  tearDown(() => container.dispose());

  test(
    'kalkulasi P&L dengan diskon > 0 dan pajak 10% menghasilkan margin eksak',
    () async {
      final posVm = container.read(posViewModelProvider.notifier);
      await posVm.loadProducts();

      final nasi = productRepo.snapshot.firstWhere((p) => p.id == 'p1');
      final matcha = productRepo.snapshot.firstWhere((p) => p.id == 'p2');

      // Tx 1: 2x Nasi Goreng (50.000, HPP 24.000), diskon 5.000, pajak 10% = 4.500 -> total 49.500
      posVm.addToCart(nasi);
      posVm.addToCart(nasi);
      posVm.setDiscount(5000);
      posVm.setCustomerName('Budi');
      await posVm.checkout(now: referenceNow);

      // Tx 2: 1x Matcha Latte (22.000, HPP 10.000), diskon 0, pajak 10% = 2.200 -> total 24.200
      posVm.addToCart(matcha);
      posVm.setPaymentMethod(PaymentMethod.ewallet);
      await posVm.checkout(now: referenceNow);

      final financeVm = container.read(financeReportViewModelProvider.notifier);
      await financeVm.loadReport(now: referenceNow);

      final summary = container.read(financeReportViewModelProvider).summary;
      expect(summary.transactionCount, 2);
      expect(summary.totalItemsSold, 3);
      expect(summary.revenue, 73700); // 49.500 + 24.200
      expect(summary.totalCogs, 34000); // 24.000 + 10.000
      expect(summary.grossProfit, 39700); // 73.700 - 34.000
      expect(summary.grossMarginPercent, closeTo(53.867, 0.01));
      expect(summary.totalDiscount, 5000);
      expect(summary.totalTax, 6700); // 4.500 + 2.200
      expect(summary.discountAndTax, 11700);
      expect(summary.netProfit, 28000); // 39.700 - 11.700
      expect(summary.netMarginPercent, closeTo(37.991, 0.01));
      expect(summary.averageTransaction, 36850); // 73.700 / 2
    },
  );

  test(
    'perubahan harga modal produk setelah transaksi tidak mengubah HPP & Laba Bersih historis',
    () async {
      final posVm = container.read(posViewModelProvider.notifier);
      final productVm = container.read(productViewModelProvider.notifier);
      await posVm.loadProducts();

      final nasi = productRepo.snapshot.firstWhere((p) => p.id == 'p1');
      // Checkout saat harga modal Nasi Goreng = 12.000
      posVm.addToCart(nasi);
      posVm.addToCart(nasi); // subtotal 50.000, pajak 5.000, total 55.000, HPP 24.000
      await posVm.checkout(now: referenceNow);

      final financeVm = container.read(financeReportViewModelProvider.notifier);
      await financeVm.loadReport(now: referenceNow);
      final beforeEdit = container.read(financeReportViewModelProvider).summary;
      expect(beforeEdit.totalCogs, 24000);
      expect(beforeEdit.grossProfit, 31000);
      expect(beforeEdit.netProfit, 26000);

      // Edit harga modal Nasi Goreng di Kelola Produk menjadi 20.000
      await productVm.saveProduct(
        existingId: nasi.id,
        name: nasi.name,
        category: nasi.category,
        sellPrice: nasi.sellPrice,
        costPrice: 20000,
        stock: 48,
      );
      expect(
        productRepo.snapshot.firstWhere((p) => p.id == 'p1').costPrice,
        20000,
      );

      // Hitung ulang P&L historis -> harus tetap memakai snapshot 12.000
      await financeVm.loadReport(now: referenceNow);
      final afterEdit = container.read(financeReportViewModelProvider).summary;
      expect(afterEdit.totalCogs, 24000);
      expect(afterEdit.grossProfit, 31000);
      expect(afterEdit.netProfit, 26000);
    },
  );

  test(
    'filter periode Semua, Hari Ini, Minggu Ini, Bulan Ini sesuai timezone lokal',
    () async {
      final posVm = container.read(posViewModelProvider.notifier);
      await posVm.loadProducts();
      final nasi = productRepo.snapshot.firstWhere((p) => p.id == 'p1');

      // 1) Hari Ini (Rabu 16 Des 2026 09:00)
      posVm.addToCart(nasi);
      await posVm.checkout(now: DateTime(2026, 12, 16, 9, 0));

      // 2) Minggu Ini tapi bukan Hari Ini (Senin 14 Des 2026 10:00)
      posVm.addToCart(nasi);
      await posVm.checkout(now: DateTime(2026, 12, 14, 10, 0));

      // 3) Bulan Ini tapi minggu lalu (Rabu 2 Des 2026 11:00)
      posVm.addToCart(nasi);
      await posVm.checkout(now: DateTime(2026, 12, 2, 11, 0));

      // 4) Bulan lalu (25 Nov 2026 12:00)
      posVm.addToCart(nasi);
      await posVm.checkout(now: DateTime(2026, 11, 25, 12, 0));

      final txVm = container.read(transactionReportViewModelProvider.notifier);

      await txVm.selectPeriod(ReportPeriod.today, now: referenceNow);
      expect(
        container.read(transactionReportViewModelProvider).transactions.length,
        1,
      );

      await txVm.selectPeriod(ReportPeriod.thisWeek, now: referenceNow);
      expect(
        container.read(transactionReportViewModelProvider).transactions.length,
        2,
      );

      await txVm.selectPeriod(ReportPeriod.thisMonth, now: referenceNow);
      expect(
        container.read(transactionReportViewModelProvider).transactions.length,
        3,
      );

      await txVm.selectPeriod(ReportPeriod.all, now: referenceNow);
      expect(
        container.read(transactionReportViewModelProvider).transactions.length,
        4,
      );
    },
  );

  test('periode kosong menghasilkan 0 tanpa NaN/Infinity', () async {
    final financeVm = container.read(financeReportViewModelProvider.notifier);
    await financeVm.selectPeriod(ReportPeriod.today, now: referenceNow);

    final summary = container.read(financeReportViewModelProvider).summary;
    expect(summary.transactionCount, 0);
    expect(summary.revenue, 0);
    expect(summary.totalCogs, 0);
    expect(summary.grossProfit, 0);
    expect(summary.netProfit, 0);
    expect(summary.grossMarginPercent, 0.0);
    expect(summary.netMarginPercent, 0.0);
    expect(summary.averageTransaction, 0);
  });
}
