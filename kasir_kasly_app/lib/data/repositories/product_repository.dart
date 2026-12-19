import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local/app_database.dart';
import '../local/daos/product_dao.dart';
import '../models/product_model.dart';

abstract class ProductRepository {
  Future<List<ProductModel>> getProducts({String? category, String? query});
  Future<void> saveProduct(ProductModel product);
  Future<void> deleteProduct(String productId);
  Future<void> seedSampleProducts(List<ProductModel> products);
}

class LocalProductRepository implements ProductRepository {
  LocalProductRepository(this._dao);

  final ProductDao _dao;

  @override
  Future<List<ProductModel>> getProducts({String? category, String? query}) {
    return _dao.getActiveProducts(category: category, query: query);
  }

  @override
  Future<void> saveProduct(ProductModel product) {
    return _dao.upsertProductAndEnqueue(product);
  }

  @override
  Future<void> deleteProduct(String productId) {
    return _dao.softDeleteProductAndEnqueue(productId);
  }

  @override
  Future<void> seedSampleProducts(List<ProductModel> products) {
    return _dao.seedSampleProductsAndEnqueue(products);
  }
}

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return LocalProductRepository(ProductDao(AppDatabase.instance));
});
