import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFDBEAFE);

  static const Color canvas = Color(0xFFF8FAFC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderInput = Color(0xFFCBD5E1);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  static const Color kpiBlueBg = Color(0xFFEFF6FF);
  static const Color kpiMintBg = Color(0xFFECFDF5);
  static const Color kpiMintCardBorder = Color(0xFFD1FAE5);
  static const Color kpiMintBorder = Color(0xFFBBF7D0);
  static const Color kpiAmberBg = Color(0xFFFFFBEB);
  static const Color kpiAmberIconBg = Color(0xFFFEF3C7);
  static const Color kpiLavenderBg = Color(0xFFF5F3FF);
  static const Color kpiLavenderBorder = Color(0xFFEDE9FE);
  static const Color kpiPurpleAccent = Color(0xFF7C3AED);
  static const Color stockPillBg = Color(0xFFDCFCE7);

  static const Color pnlTitleGreen = Color(0xFF15803D);
  static const Color pnlGradientStart = Color(0xFFF0FDF4);
  static const Color pnlGradientEnd = Color(0xFFECFDF5);
  static const Color pnlDividerSoft = Color(0xFFDCFCE7);

  static const Color success = Color(0xFF16A34A);
  static const Color danger = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primary, primaryLight],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const LinearGradient pnlGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pnlGradientStart, pnlGradientEnd],
  );
}
