import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/product_model.dart';
import '../../navigation/view/category_widgets.dart';
import '../../navigation/view/kasly_app_bar.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';
import '../viewmodel/product_view_model.dart';
import 'widgets/product_form_sheet.dart';

class ManageProductsScreen extends ConsumerWidget {
  const ManageProductsScreen({super.key, required this.onOpenDrawer});

  final VoidCallback onOpenDrawer;

  void _openProductForm(BuildContext context, {ProductModel? product}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProductFormSheet(product: product),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(productViewModelProvider);
    final vm = ref.read(productViewModelProvider.notifier);
    final profile = ref.watch(
      startupViewModelProvider.select((s) => s.profile),
    );
    final categories = buildCategoryFilterList(
      presets: profile.defaultCategories,
      existingProductCategories: state.allProducts.map((p) => p.category),
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_add_product'),
        onPressed: () => _openProductForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Menu',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          KaslyGradientAppBar(
            title: 'Kelola Produk',
            subtitle: 'Manage menu dan stok produk',
            centerTitle: true,
            onMenuTap: onOpenDrawer,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  CategoryFilterBar(
                    selected: state.selectedCategory,
                    categories: categories,
                    onSelected: vm.selectCategory,
                  ),
                  Expanded(
                    child: state.isLoading && state.allProducts.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                            itemCount: state.filteredProducts.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _InventoryHeroCard(
                                    totalValue: state.totalInventoryValue,
                                    productCount: state.productTypeCount,
                                    totalStock: state.totalStock,
                                    estimatedProfit: state.estimatedProfit,
                                  ),
                                );
                              }
                              final product = state.filteredProducts[index - 1];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ProductInventoryRow(
                                  product: product,
                                  onTap: () => _openProductForm(
                                    context,
                                    product: product,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryHeroCard extends StatelessWidget {
  const _InventoryHeroCard({
    required this.totalValue,
    required this.productCount,
    required this.totalStock,
    required this.estimatedProfit,
  });

  final int totalValue;
  final int productCount;
  final int totalStock;
  final int estimatedProfit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332563EB),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Nilai Barang',
                      style: AppTypography.appBarSubtitle,
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.formatRupiah(totalValue),
                        style: AppTypography.heroValue,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroSubCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Jenis Produk',
                  value: '$productCount',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroSubCard(
                  icon: Icons.layers_outlined,
                  label: 'Total Stok',
                  value: '$totalStock Pcs',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroSubCard(
                  icon: Icons.show_chart_rounded,
                  label: 'Est. Profit',
                  value: CurrencyFormatter.formatRupiah(estimatedProfit),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroSubCard extends StatelessWidget {
  const _HeroSubCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Color(0xCCFFFFFF)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: AppTypography.headingFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductInventoryRow extends StatelessWidget {
  const _ProductInventoryRow({required this.product, required this.onTap});

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outOfStock = product.stock <= 0;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('inventory_row_${product.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              CategoryIconBadge(category: product.category, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: outOfStock
                            ? const Color(0xFFFEE2E2)
                            : AppColors.stockPillBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Stok: ${product.stock}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              outOfStock ? AppColors.danger : AppColors.success,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatRupiah(product.sellPrice),
                    style: AppTypography.cardPrice,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Modal: ${CurrencyFormatter.formatRupiah(product.costPrice)}',
                    style: AppTypography.cardCaption,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
