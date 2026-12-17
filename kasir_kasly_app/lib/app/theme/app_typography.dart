import 'package:flutter/material.dart';
import 'app_colors.dart';

// shortcut: uses declared Plus Jakarta Sans / DM Sans families with system sans fallback so the APK stays 100% offline-safe; add bundled .ttf assets under fonts/ when custom font files are added.
abstract final class AppTypography {
  static const String headingFamily = 'Plus Jakarta Sans';
  static const String bodyFamily = 'DM Sans';
  static const List<String> fallback = ['Roboto', 'sans-serif'];
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle appBarTitle = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.3,
  );

  static const TextStyle appBarSubtitle = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Color(0xD9FFFFFF),
    height: 1.3,
  );

  static const TextStyle heroValue = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    fontFeatures: tabular,
    height: 1.2,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.35,
  );

  static const TextStyle cardPrice = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
    fontFeatures: tabular,
    height: 1.3,
  );

  static const TextStyle cardCaption = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    fontFeatures: tabular,
    height: 1.35,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static const TextStyle priceTabular = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle pnlNetProfit = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.success,
    fontFeatures: tabular,
    height: 1.2,
  );

  static const TextStyle kpiValue = TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fallback,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
    height: 1.2,
  );
}
