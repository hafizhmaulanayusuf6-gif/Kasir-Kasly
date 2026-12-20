import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/uuid_generator.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../sync/viewmodel/sync_view_model.dart';

class ProductState {
  const ProductState({
    this.allProducts = const [],
    this.selectedCategory = 'Semua',
    this.isLoading = false,
    this.errorMessage,
  });

  final List<ProductModel> allProducts;
  final String selectedCategory;
  final bool isLoading;
  final String? errorMessage;

  List<ProductModel> get filteredProducts {
    if (selectedCategory == 'Semua') return allProducts;
    return allProducts.where((p) => p.category == selectedCategory).toList();
  }

  int get totalInventoryValue => filteredProducts.fold<int>(
        0,
        (sum, p) => sum + (p.sellPrice * p.stock),
      );

  int get productTypeCount => filteredProducts.length;

  int get totalStock => filteredProducts.fold<int>(
        0,
        (sum, p) => sum + p.stock,
      );

  int get estimatedProfit => filteredProducts.fold<int>(
        0,
        (sum, p) => sum + ((p.sellPrice - p.costPrice) * p.stock),
      );

  ProductState copyWith({
    List<ProductModel>? allProducts,
    String? selectedCategory,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProductState(
      allProducts: allProducts ?? this.allProducts,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProductViewModel extends Notifier<ProductState> {
  @override
  ProductState build() {
    Future.microtask(loadProducts);
    return const ProductState(isLoading: true);
  }

  ProductRepository get _repo => ref.read(productRepositoryProvider);

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final products = await _repo.getProducts();
      state = state.copyWith(allProducts: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat produk: $e',
      );
    }
  }

  void selectCategory(String category) {
    state = state.copyWith(selectedCategory: category, clearError: true);
  }

  Future<bool> saveProduct({
    String? existingId,
    required String name,
    required String category,
    required int sellPrice,
    required int costPrice,
    required int stock,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(errorMessage: 'Nama produk wajib diisi.');
      return false;
    }
    if (sellPrice < 0 || costPrice < 0 || stock < 0) {
      state = state.copyWith(errorMessage: 'Harga dan stok tidak boleh negatif.');
      return false;
    }

    try {
      final product = ProductModel(
        id: existingId ?? UuidGenerator.v4(),
        name: trimmed,
        category: category,
        sellPrice: sellPrice,
        costPrice: costPrice,
        stock: stock,
        updatedAt: DateTime.now(),
      );
      await _repo.saveProduct(product);
      await loadProducts();
      ref.invalidate(pendingOutboxCountProvider);
      unawaited(ref.read(syncViewModelProvider.notifier).triggerBackgroundSync());
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Gagal menyimpan produk: $e');
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      await _repo.deleteProduct(productId);
      await loadProducts();
      ref.invalidate(pendingOutboxCountProvider);
      unawaited(ref.read(syncViewModelProvider.notifier).triggerBackgroundSync());
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Gagal menghapus produk: $e');
      return false;
    }
  }
}

final productViewModelProvider =
    NotifierProvider<ProductViewModel, ProductState>(ProductViewModel.new);
