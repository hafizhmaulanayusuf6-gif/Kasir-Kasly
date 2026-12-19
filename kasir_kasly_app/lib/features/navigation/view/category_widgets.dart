import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

const List<String> kFilterCategories = ['Semua', 'Makanan', 'Minuman', 'Snack'];

List<String> buildCategoryFilterList({
  required List<String> presets,
  Iterable<String> existingProductCategories = const [],
}) {
  final result = <String>['Semua'];
  final seen = <String>{'semua'};

  void addIfNew(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final key = trimmed.toLowerCase();
    if (seen.add(key)) {
      result.add(trimmed);
    }
  }

  for (final preset in presets) {
    addIfNew(preset);
  }
  for (final cat in existingProductCategories) {
    addIfNew(cat);
  }
  return result;
}

IconData categoryIcon(String category) => switch (category.toLowerCase()) {
      'semua' => Icons.grid_view_rounded,
      'minuman' => Icons.local_bar_outlined,
      'snack' => Icons.cookie_outlined,
      'makanan' => Icons.restaurant_outlined,
      'sembako' => Icons.local_grocery_store_outlined,
      'kebutuhan' => Icons.shopping_basket_outlined,
      'atasan' || 'bawahan' || 'pakaian' => Icons.checkroom_outlined,
      'aksesoris' => Icons.watch_outlined,
      'layanan' || 'jasa' => Icons.handyman_outlined,
      'paket' => Icons.card_giftcard_outlined,
      _ => Icons.inventory_2_outlined,
    };

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.category,
    this.size = 40,
  });

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final lower = category.toLowerCase();
    final isCoolTone = lower == 'minuman' ||
        lower == 'layanan' ||
        lower == 'jasa' ||
        lower == 'atasan' ||
        lower == 'bawahan';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isCoolTone ? AppColors.primarySoft : AppColors.kpiAmberIconBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        categoryIcon(category),
        size: 20,
        color: isCoolTone ? AppColors.primary : AppColors.warning,
      ),
    );
  }
}

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.categories = kFilterCategories,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final List<String> categories;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final active = category == selected;
          return Material(
            color: active ? AppColors.primary : AppColors.card,
            shape: StadiumBorder(
              side: active
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.borderSubtle),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onSelected(category),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        categoryIcon(category),
                        size: 16,
                        color: active ? Colors.white : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        category,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w500,
                          color:
                              active ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
