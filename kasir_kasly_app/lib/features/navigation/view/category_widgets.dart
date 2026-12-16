import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

const List<String> kFilterCategories = ['Semua', 'Makanan', 'Minuman', 'Snack'];

IconData categoryIcon(String category) => switch (category) {
      'Minuman' => Icons.local_bar_outlined,
      'Snack' => Icons.cookie_outlined,
      'Makanan' => Icons.restaurant_outlined,
      _ => Icons.grid_view_rounded,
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
    final isDrink = category == 'Minuman';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDrink ? AppColors.primarySoft : AppColors.kpiAmberIconBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        categoryIcon(category),
        size: 20,
        color: isDrink ? AppColors.primary : AppColors.warning,
      ),
    );
  }
}

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: kFilterCategories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = kFilterCategories[index];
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
