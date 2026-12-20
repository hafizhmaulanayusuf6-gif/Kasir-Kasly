import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kasly_app/data/models/pnl_summary_model.dart';
import 'package:kasir_kasly_app/data/models/product_model.dart';
import 'package:kasir_kasly_app/data/models/transaction_model.dart';
import 'package:kasir_kasly_app/data/repositories/product_repository.dart';
import 'package:kasir_kasly_app/data/repositories/transaction_repository.dart';
import 'package:kasir_kasly_app/features/pos/viewmodel/pos_view_model.dart';

class FakeProductRepository implements ProductRepository {
  FakeProductRepository(List<ProductModel> initial)
      : _items = List<ProductModel>.from(initial);

  final List<ProductModel> _items;

  List<ProductModel> get snapshot => List.unmodifiable(_items);

  @override
  Future<List<ProductModel>> getProducts({
    String? category,
    String? query,
  }) async {
    return _items.where((p) {
      if (p.isDeleted) return false;
      if (category != null && category != 'Semua' && p.category != category) {
        return false;
      }
      if (query != null &&
          query.trim().isNotEmpty &&
          !p.name.toLowerCase().contains(query.trim().toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<void> saveProduct(ProductModel product) async {
    final idx = _items.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _items[idx] = product;
    } else {
      _items.add(product);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final idx = _items.indexWhere((p) => p.id == productId);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(isDeleted: true);
    }
  }

  @override
  Future<void> seedSampleProducts(List<ProductModel> products) async {
    for (final product in products) {
      if (!_items.any((p) => p.id == product.id)) {
        _items.add(product);
      }
    }
  }

  void deductStock(String productId, int qty) {
    final idx = _items.indexWhere((p) => p.id == productId);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(stock: _items[idx].stock - qty);
    }
  }
}

class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository(this._productRepo);

  final FakeProductRepository _productRepo;
  final List<TransactionModel> savedTransactions = [];

  @override
  Future<void> checkoutAtomic(TransactionModel transaction) async {
    for (final item in transaction.items) {
      _productRepo.deductStock(item.productId, item.qty);
    }
    savedTransactions.add(transaction);
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    required ReportPeriod period,
    DateTime? now,
  }) async {
    final range = period.resolveRange(now: now);
    final filtered = savedTransactions
        .where((tx) => range.contains(tx.createdAt))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  @override
  Future<TransactionPageResult> getTransactionsPage(
    TransactionQueryFilter filter, {
    DateTime? now,
  }) async {
    final range = filter.period.resolveRange(now: now);
    final query = filter.searchQuery.trim().toLowerCase();

    final matched = savedTransactions.where((tx) {
      if (!range.contains(tx.createdAt)) return false;
      if (query.isNotEmpty &&
          !tx.receiptCode.toLowerCase().contains(query) &&
          !tx.customerName.toLowerCase().contains(query)) {
        return false;
      }
      if (filter.paymentMethod != null &&
          tx.paymentMethod != filter.paymentMethod) {
        return false;
      }
      if (filter.syncStatus != null &&
          filter.syncStatus!.isNotEmpty &&
          tx.syncStatus != filter.syncStatus) {
        return false;
      }
      return true;
    }).toList();

    matched.sort((a, b) {
      return switch (filter.sortOrder) {
        TransactionSortOrder.newest => b.createdAt.compareTo(a.createdAt),
        TransactionSortOrder.highestTotal => () {
            final cmp = b.total.compareTo(a.total);
            return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
          }(),
        TransactionSortOrder.lowestTotal => () {
            final cmp = a.total.compareTo(b.total);
            return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
          }(),
      };
    });

    final total = matched.length;
    if (filter.offset >= total) {
      return TransactionPageResult(
        items: const [],
        totalMatchedCount: total,
        hasMore: false,
      );
    }

    final slice = matched.skip(filter.offset).take(filter.limit).toList();
    return TransactionPageResult(
      items: slice,
      totalMatchedCount: total,
      hasMore: filter.offset + slice.length < total,
    );
  }

  @override
  Future<PnlSummaryModel> getPnlSummary({
    required ReportPeriod period,
    DateTime? now,
  }) async {
    final list = await getTransactions(period: period, now: now);
    if (list.isEmpty) return PnlSummaryModel.empty(period);

    var revenue = 0;
    var totalCogs = 0;
    var totalDiscount = 0;
    var totalTax = 0;
    var totalItemsSold = 0;
    DateTime? earliest;
    DateTime? latest;

    for (final tx in list) {
      revenue += tx.total;
      totalDiscount += tx.discount;
      totalTax += tx.tax;
      // Strictly aggregate from transaction_items.unitCostPrice snapshot.
      for (final item in tx.items) {
        totalItemsSold += item.qty;
        totalCogs += item.qty * item.unitCostPrice;
      }
      if (earliest == null || tx.createdAt.isBefore(earliest)) {
        earliest = tx.createdAt;
      }
      if (latest == null || tx.createdAt.isAfter(latest)) {
        latest = tx.createdAt;
      }
    }

    return PnlSummaryModel(
      period: period,
      revenue: revenue,
      totalCogs: totalCogs,
      totalDiscount: totalDiscount,
      totalTax: totalTax,
      transactionCount: list.length,
      totalItemsSold: totalItemsSold,
      earliestTransactionAt: earliest,
      latestTransactionAt: latest,
    );
  }

  @override
  Future<int> getPendingOutboxCount() async => savedTransactions.length;
}

void main() {
  late FakeProductRepository productRepo;
  late FakeTransactionRepository txRepo;
  late ProviderContainer container;

  final now = DateTime(2026, 2, 21, 3, 31);
  final pisang = ProductModel(
    id: 'p1',
    name: 'Pisang Goreng Keju',
    category: 'Snack',
    sellPrice: 12000,
    costPrice: 6000,
    stock: 2,
    updatedAt: now,
  );
  final matcha = ProductModel(
    id: 'p2',
    name: 'Matcha Latte Ice',
    category: 'Minuman',
    sellPrice: 22000,
    costPrice: 10000,
    stock: 5,
    updatedAt: now,
  );
  final habis = ProductModel(
    id: 'p3',
    name: 'Kentang Habis',
    category: 'Snack',
    sellPrice: 15000,
    costPrice: 7000,
    stock: 0,
    updatedAt: now,
  );

  setUp(() {
    productRepo = FakeProductRepository([pisang, matcha, habis]);
    txRepo = FakeTransactionRepository(productRepo);
    container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(productRepo),
        transactionRepositoryProvider.overrideWithValue(txRepo),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('validasi stok menolak item habis dan qty melebihi stok lokal', () async {
    final vm = container.read(posViewModelProvider.notifier);
    await vm.loadProducts();

    expect(vm.addToCart(habis), isFalse);
    expect(container.read(posViewModelProvider).errorMessage, isNotNull);

    expect(vm.addToCart(pisang), isTrue);
    expect(vm.addToCart(pisang), isTrue);
    expect(vm.addToCart(pisang), isFalse);

    final state = container.read(posViewModelProvider);
    expect(state.totalCartItems, 2);
    expect(state.errorMessage, contains('tersisa 2'));
  });

  test('kalkulasi subtotal, diskon, pajak 10%, HPP, laba kotor & laba bersih',
      () async {
    final vm = container.read(posViewModelProvider.notifier);
    await vm.loadProducts();

    vm.addToCart(pisang); // 12.000 (HPP 6.000)
    vm.addToCart(pisang); // 24.000 (HPP 12.000)
    vm.addToCart(matcha); // +22.000 -> subtotal 46.000 (HPP 22.000)

    var state = container.read(posViewModelProvider);
    expect(state.subtotal, 46000);
    expect(state.tax, 4600);
    expect(state.total, 50600);
    expect(state.totalCogs, 22000);
    expect(state.grossProfit, 28600);
    expect(state.netProfit, 24000);

    vm.setDiscount(6000);
    state = container.read(posViewModelProvider);
    expect(state.effectiveDiscount, 6000);
    expect(state.tax, 4000); // 10% * (46.000 - 6.000)
    expect(state.total, 44000); // 40.000 + 4.000
    expect(state.totalCogs, 22000);
    expect(state.grossProfit, 22000); // 44.000 - 22.000
    expect(state.netProfit, 12000); // 22.000 - (6.000 + 4.000)

    // Diskon melebihi subtotal harus di-clamp ke subtotal
    vm.setDiscount(999999);
    state = container.read(posViewModelProvider);
    expect(state.effectiveDiscount, 46000);
    expect(state.tax, 0);
    expect(state.total, 0);
  });

  test('checkout menyimpan snapshot HPP, memotong stok, dan mereset keranjang',
      () async {
    final vm = container.read(posViewModelProvider.notifier);
    await vm.loadProducts();

    vm.addToCart(pisang);
    vm.addToCart(matcha);
    vm.setPaymentMethod(PaymentMethod.ewallet);

    final tx = await vm.checkout(now: now);
    expect(tx, isNotNull);
    expect(tx!.receiptCode, startsWith('#TRX'));
    expect(tx.clientUuid, isNotEmpty);
    expect(tx.customerName, 'Pelanggan Umum');
    expect(tx.paymentMethod, PaymentMethod.ewallet);
    expect(tx.subtotal, 34000);
    expect(tx.tax, 3400);
    expect(tx.total, 37400);
    expect(tx.totalCogs, 16000);
    expect(tx.items.length, 2);
    expect(tx.items.first.unitCostPrice, 6000);

    // Stok terpotong & keranjang kembali kosong
    final updatedPisang =
        productRepo.snapshot.firstWhere((p) => p.id == pisang.id);
    expect(updatedPisang.stock, 1);
    expect(container.read(posViewModelProvider).cart, isEmpty);
    expect(txRepo.savedTransactions.length, 1);
  });

  test(
      'kalkulator kembalian CASH: uang pas, uang lebih, tolak uang kurang, reset saat EWALLET',
      () async {
    final vm = container.read(posViewModelProvider.notifier);
    await vm.loadProducts();

    // 1x Matcha Latte = 22.000 + 10% pajak = 24.200
    vm.addToCart(matcha);
    var state = container.read(posViewModelProvider);
    expect(state.total, 24200);
    expect(state.cashReceived, isNull);
    expect(state.effectiveCashReceived, 24200);
    expect(state.cashChange, 0);
    expect(state.isCashInsufficient, isFalse);

    // Uang kurang -> ditolak saat checkout
    vm.setCashReceived(20000);
    state = container.read(posViewModelProvider);
    expect(state.isCashInsufficient, isTrue);
    expect(state.cashChange, -4200);
    final blockedTx = await vm.checkout(now: now);
    expect(blockedTx, isNull);
    expect(container.read(posViewModelProvider).errorMessage,
        contains('Rp 4.200'));
    expect(txRepo.savedTransactions, isEmpty);

    // Uang lebih -> kembalian tepat
    vm.setCashReceived(50000);
    state = container.read(posViewModelProvider);
    expect(state.isCashInsufficient, isFalse);
    expect(state.cashChange, 25800);

    // Ganti ke EWALLET -> cashReceived otomatis direset
    vm.setPaymentMethod(PaymentMethod.ewallet);
    expect(container.read(posViewModelProvider).cashReceived, isNull);
    expect(container.read(posViewModelProvider).isCashInsufficient, isFalse);

    // Kembali ke CASH & checkout dengan uang lebih -> reset setelah sukses
    vm.setPaymentMethod(PaymentMethod.cash);
    vm.setCashReceived(50000);
    final okTx = await vm.checkout(now: now);
    expect(okTx, isNotNull);
    expect(container.read(posViewModelProvider).cashReceived, isNull);
    expect(txRepo.savedTransactions.length, 1);
  });
}
