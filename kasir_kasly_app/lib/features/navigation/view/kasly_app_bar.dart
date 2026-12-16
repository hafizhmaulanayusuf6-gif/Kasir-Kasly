import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

class KaslyGradientAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const KaslyGradientAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onMenuTap,
    this.centerTitle = false,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final VoidCallback onMenuTap;
  final bool centerTitle;
  final Widget? trailing;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.only(top: topPadding),
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: SizedBox(
        height: 68,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: 'Buka menu navigasi',
                  onPressed: onMenuTap,
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: centerTitle
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.appBarTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.appBarSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: trailing,
                )
              else if (centerTitle)
                const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}
