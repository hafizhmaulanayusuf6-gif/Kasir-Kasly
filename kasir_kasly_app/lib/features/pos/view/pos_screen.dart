import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/product_model.dart';
import '../../navigation/view/category_widgets.dart';
import '../../navigation/view/kasly_app_bar.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';
import '../../products/viewmodel/product_view_model.dart';
import '../viewmodel/pos_view_model.dart';
import 'widgets/checkout_bottom_sheet.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key, required this.onOpenDrawer});

  final VoidCallback onOpenDrawer;

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCheckoutSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CheckoutBottomSheet(),
    );
  }

  void _onAddProduct(ProductModel product) {
    final added = ref.read(posViewModelProvider.notifier).addToCart(product);
    if (!added && mounted) {
      final msg = ref.read(posViewModelProvider).errorMessage;
      if (msg != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posViewModelProvider);
    final vm = ref.read(posViewModelProvider.notifier);
    final profile = ref.watch(
      startupViewModelProvider.select((s) => s.profile),
    );
    final allProducts = ref.watch(
      productViewModelProvider.select((s) => s.allProducts),
    );
    final categories = buildCategoryFilterList(
      presets: profile.defaultCategories,
      existingProductCategories: [
        ...allProducts.map((p) => p.category),
        ...state.products.map((p) => p.category),
      ],
    );
    final subtitle = profile.address.isNotEmpty
        ? profile.address
        : 'Kelola penjualan dengan mudah';

    return Column(
      children: [
        KaslyGradientAppBar(
          title: profile.storeName,
          subtitle: subtitle,
          onMenuTap: widget.onOpenDrawer,
          trailing: _CartAppBarButton(
            count: state.totalCartItems,
            onTap: _openCheckoutSheet,
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    const SizedBox(height: 10),
                    CategoryFilterBar(
                      selected: state.selectedCategory,
                      categories: categories,
                      onSelected: vm.selectCategory,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: TextField(
                        key: const Key('pos_search_field'),
                        controller: _searchController,
                        onChanged: vm.updateSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'Cari menu...',
                          hintStyle: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          suffixIcon: state.searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchController.clear();
                                    vm.updateSearchQuery('');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildProductGrid(state),
                    ),
                  ],
                ),
                if (state.totalCartItems > 0)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: _FloatingCartBar(
                      itemCount: state.totalCartItems,
                      subtotal: state.subtotal,
                      onCheckoutTap: _openCheckoutSheet,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductGrid(PosState state) {
    if (state.isLoading && state.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                state.searchQuery.isEmpty
                    ? 'Belum ada produk di kategori ini.'
                    : 'Menu "${state.searchQuery}" tidak ditemukan.',
                style: AppTypography.body,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 3 : 2;
        final bottomPadding = state.totalCartItems > 0 ? 92.0 : 20.0;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 182,
          ),
          itemCount: state.products.length,
          itemBuilder: (context, index) {
            final product = state.products[index];
            final inCartQty = state.cart[product.id]?.qty ?? 0;
            return _ProductGridCard(
              product: product,
              inCartQty: inCartQty,
              onAddTap: () => _onAddProduct(product),
            );
          },
        );
      },
    );
  }
}

class _CartAppBarButton extends StatelessWidget {
  const _CartAppBarButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Material(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('pos_cart_button'),
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({
    required this.product,
    required this.inCartQty,
    required this.onAddTap,
  });

  final ProductModel product;
  final int inCartQty;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final outOfStock = product.stock <= 0;
    final atLimit = inCartQty >= product.stock;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: inCartQty > 0 ? AppColors.primary : AppColors.borderSubtle,
          width: inCartQty > 0 ? 1.4 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryIconBadge(category: product.category),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: outOfStock
                        ? const Color(0xFFFEE2E2)
                        : AppColors.stockPillBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${product.stock}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: outOfStock ? AppColors.danger : AppColors.success,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              product.name,
              style: AppTypography.cardTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CurrencyFormatter.formatRupiah(product.sellPrice),
                        style: AppTypography.cardPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'modal: ${CurrencyFormatter.formatRupiah(product.costPrice)}',
                        style: AppTypography.cardCaption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Semantics(
                  button: true,
                  label: 'Tambah ${product.name} ke keranjang',
                  child: InkResponse(
                    key: Key('add_product_${product.id}'),
                    onTap: onAddTap,
                    radius: 24,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: (outOfStock || atLimit)
                                ? AppColors.borderInput
                                : AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: inCartQty > 0
                                ? Text(
                                    '$inCartQty',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingCartBar extends StatelessWidget {
  const _FloatingCartBar({
    required this.itemCount,
    required this.subtotal,
    required this.onCheckoutTap,
  });

  final int itemCount;
  final int subtotal;
  final VoidCallback onCheckoutTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D2563EB),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$itemCount item di keranjang',
                  style: AppTypography.appBarSubtitle,
                ),
                Text(
                  CurrencyFormatter.formatRupiah(subtotal),
                  style: const TextStyle(
                    fontFamily: AppTypography.headingFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('pos_floating_checkout_btn'),
              borderRadius: BorderRadius.circular(12),
              onTap: onCheckoutTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Checkout',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
