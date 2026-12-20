import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../finance/viewmodel/finance_report_view_model.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';
import '../../products/viewmodel/product_view_model.dart';
import '../../sync/viewmodel/sync_view_model.dart';
import '../../transactions/viewmodel/transaction_report_view_model.dart';

class CartItem {
  const CartItem({required this.product, required this.qty});

  final ProductModel product;
  final int qty;

  int get lineSubtotal => product.sellPrice * qty;
  int get lineCogs => product.costPrice * qty;

  CartItem copyWith({ProductModel? product, int? qty}) => CartItem(
        product: product ?? this.product,
        qty: qty ?? this.qty,
      );
}

class PosState {
  const PosState({
    this.products = const [],
    this.selectedCategory = 'Semua',
    this.searchQuery = '',
    this.cart = const {},
    this.taxRatePercent = 10,
    this.discount = 0,
    this.customerName = '',
    this.paymentMethod = PaymentMethod.cash,
    this.cashReceived,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final List<ProductModel> products;
  final String selectedCategory;
  final String searchQuery;
  final Map<String, CartItem> cart;
  final int taxRatePercent;
  final int discount;
  final String customerName;
  final PaymentMethod paymentMethod;
  final int? cashReceived;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  List<CartItem> get cartItems => cart.values.toList();

  int get totalCartItems =>
      cart.values.fold<int>(0, (sum, item) => sum + item.qty);

  int get subtotal =>
      cart.values.fold<int>(0, (sum, item) => sum + item.lineSubtotal);

  int get effectiveDiscount => discount.clamp(0, subtotal);

  int get tax => (((subtotal - effectiveDiscount) * taxRatePercent) / 100).round();

  int get total => (subtotal - effectiveDiscount) + tax;

  int get totalCogs =>
      cart.values.fold<int>(0, (sum, item) => sum + item.lineCogs);

  int get grossProfit => total - totalCogs;

  int get netProfit => grossProfit - (effectiveDiscount + tax);

  int get effectiveCashReceived => cashReceived ?? total;

  int get cashChange => effectiveCashReceived - total;

  bool get isCashInsufficient =>
      paymentMethod == PaymentMethod.cash &&
      cashReceived != null &&
      cashReceived! < total;

  PosState copyWith({
    List<ProductModel>? products,
    String? selectedCategory,
    String? searchQuery,
    Map<String, CartItem>? cart,
    int? taxRatePercent,
    int? discount,
    String? customerName,
    PaymentMethod? paymentMethod,
    int? cashReceived,
    bool clearCashReceived = false,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PosState(
      products: products ?? this.products,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      cart: cart ?? this.cart,
      taxRatePercent: taxRatePercent ?? this.taxRatePercent,
      discount: discount ?? this.discount,
      customerName: customerName ?? this.customerName,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashReceived:
          clearCashReceived ? null : (cashReceived ?? this.cashReceived),
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PosViewModel extends Notifier<PosState> {
  @override
  PosState build() {
    ref.listen(startupViewModelProvider, (_, next) {
      if (next.profile.isSetupCompleted &&
          state.taxRatePercent != next.profile.taxRatePercent) {
        state = state.copyWith(taxRatePercent: next.profile.taxRatePercent);
      }
    });
    final initialProfile = ref.read(startupViewModelProvider).profile;
    final initialTax = initialProfile.isSetupCompleted
        ? initialProfile.taxRatePercent
        : 10;
    Future.microtask(loadProducts);
    return PosState(isLoading: true, taxRatePercent: initialTax);
  }

  ProductRepository get _productRepo => ref.read(productRepositoryProvider);
  TransactionRepository get _txRepo => ref.read(transactionRepositoryProvider);

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _productRepo.getProducts(
        category: state.selectedCategory,
        query: state.searchQuery,
      );
      state = state.copyWith(products: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat menu: $e',
      );
    }
  }

  Future<void> selectCategory(String category) async {
    if (state.selectedCategory == category) return;
    state = state.copyWith(selectedCategory: category, clearError: true);
    await loadProducts();
  }

  Future<void> updateSearchQuery(String query) async {
    state = state.copyWith(searchQuery: query, clearError: true);
    await loadProducts();
  }

  bool addToCart(ProductModel product) {
    final existing = state.cart[product.id];
    final nextQty = (existing?.qty ?? 0) + 1;
    if (product.stock <= 0 || nextQty > product.stock) {
      state = state.copyWith(
        errorMessage:
            'Stok ${product.name} tidak mencukupi (tersisa ${product.stock}).',
      );
      return false;
    }

    final updated = Map<String, CartItem>.from(state.cart);
    updated[product.id] = CartItem(product: product, qty: nextQty);
    state = state.copyWith(cart: updated, clearError: true);
    return true;
  }

  void decrementFromCart(String productId) {
    final existing = state.cart[productId];
    if (existing == null) return;

    final updated = Map<String, CartItem>.from(state.cart);
    if (existing.qty <= 1) {
      updated.remove(productId);
    } else {
      updated[productId] = existing.copyWith(qty: existing.qty - 1);
    }
    state = state.copyWith(cart: updated, clearError: true);
  }

  void removeFromCart(String productId) {
    if (!state.cart.containsKey(productId)) return;
    final updated = Map<String, CartItem>.from(state.cart)..remove(productId);
    state = state.copyWith(cart: updated, clearError: true);
  }

  void setCustomerName(String name) {
    state = state.copyWith(customerName: name, clearError: true);
  }

  void setDiscount(int discount) {
    final sanitized = discount < 0 ? 0 : discount;
    state = state.copyWith(discount: sanitized, clearError: true);
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(
      paymentMethod: method,
      clearCashReceived: method == PaymentMethod.ewallet,
      clearError: true,
    );
  }

  void setCashReceived(int? amount) {
    if (amount == null) {
      state = state.copyWith(clearCashReceived: true, clearError: true);
      return;
    }
    state = state.copyWith(
      cashReceived: amount < 0 ? 0 : amount,
      clearError: true,
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<TransactionModel?> checkout({DateTime? now}) async {
    if (state.cart.isEmpty) {
      state = state.copyWith(errorMessage: 'Keranjang masih kosong.');
      return null;
    }

    if (state.isCashInsufficient) {
      final shortfall = state.total - state.cashReceived!;
      state = state.copyWith(
        errorMessage:
            'Uang diterima kurang ${CurrencyFormatter.formatRupiah(shortfall)}.',
      );
      return null;
    }

    for (final item in state.cart.values) {
      if (item.qty > item.product.stock) {
        state = state.copyWith(
          errorMessage:
              'Stok ${item.product.name} tersisa ${item.product.stock}.',
        );
        return null;
      }
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final timestamp = now ?? DateTime.now();
      final clientUuid = UuidGenerator.v4();
      final receiptCode = '#TRX${timestamp.millisecondsSinceEpoch ~/ 1000}';
      final customer = state.customerName.trim().isEmpty
          ? 'Pelanggan Umum'
          : state.customerName.trim();

      final items = state.cart.values
          .map(
            (cartItem) => TransactionItemModel(
              id: UuidGenerator.v4(),
              transactionUuid: clientUuid,
              productId: cartItem.product.id,
              productNameSnapshot: cartItem.product.name,
              qty: cartItem.qty,
              unitSellPrice: cartItem.product.sellPrice,
              unitCostPrice: cartItem.product.costPrice,
            ),
          )
          .toList();

      final tx = TransactionModel(
        clientUuid: clientUuid,
        receiptCode: receiptCode,
        customerName: customer,
        paymentMethod: state.paymentMethod,
        subtotal: state.subtotal,
        discount: state.effectiveDiscount,
        tax: state.tax,
        total: state.total,
        totalCogs: state.totalCogs,
        grossProfit: state.grossProfit,
        netProfit: state.netProfit,
        createdAt: timestamp,
        items: items,
      );

      await _txRepo.checkoutAtomic(tx);

      state = state.copyWith(
        cart: const {},
        discount: 0,
        customerName: '',
        paymentMethod: PaymentMethod.cash,
        clearCashReceived: true,
        isSubmitting: false,
        clearError: true,
      );

      await loadProducts();
      await ref.read(productViewModelProvider.notifier).loadProducts();
      ref.invalidate(pendingOutboxCountProvider);
      ref.invalidate(transactionReportViewModelProvider);
      ref.invalidate(financeReportViewModelProvider);
      unawaited(ref.read(syncViewModelProvider.notifier).triggerBackgroundSync());
      return tx;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Checkout gagal: $e',
      );
      return null;
    }
  }
}

final posViewModelProvider =
    NotifierProvider<PosViewModel, PosState>(PosViewModel.new);
