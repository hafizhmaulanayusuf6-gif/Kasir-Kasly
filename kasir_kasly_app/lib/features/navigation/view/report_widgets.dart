import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../data/models/transaction_model.dart';

enum KpiTone { blue, mint, amber, lavender }

class PeriodFilterBar extends StatelessWidget {
  const PeriodFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ReportPeriod selected;
  final ValueChanged<ReportPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: ReportPeriod.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final period = ReportPeriod.values[index];
          final active = period == selected;
          return Material(
            color: active ? AppColors.primary : AppColors.card,
            shape: StadiumBorder(
              side: active
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.borderSubtle),
            ),
            child: InkWell(
              key: Key('period_chip_${period.name}'),
              customBorder: const StadiumBorder(),
              onTap: () => onSelected(period),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    child: Text(
                      period.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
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

class KpiPastelCard extends StatelessWidget {
  const KpiPastelCard({
    super.key,
    required this.tone,
    required this.label,
    required this.value,
    required this.icon,
  });

  final KpiTone tone;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final (bg, border, accent) = switch (tone) {
      KpiTone.blue => (
          AppColors.kpiBlueBg,
          AppColors.primarySoft,
          AppColors.primary,
        ),
      KpiTone.mint => (
          AppColors.kpiMintBg,
          AppColors.kpiMintCardBorder,
          AppColors.success,
        ),
      KpiTone.amber => (
          AppColors.kpiAmberBg,
          AppColors.kpiAmberIconBg,
          AppColors.warning,
        ),
      KpiTone.lavender => (
          AppColors.kpiLavenderBg,
          AppColors.kpiLavenderBorder,
          AppColors.kpiPurpleAccent,
        ),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 16, color: accent),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTypography.kpiValue),
          ),
        ],
      ),
    );
  }
}

class SyncStatusPill extends StatelessWidget {
  const SyncStatusPill({super.key, required this.syncStatus});

  final String syncStatus;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (syncStatus) {
      'synced' => ('Synced', AppColors.success),
      'failed' => ('Gagal Sync', AppColors.danger),
      _ => ('Pending', AppColors.warning),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class PaymentMethodBadge extends StatelessWidget {
  const PaymentMethodBadge({super.key, required this.method});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final isCash = method == PaymentMethod.cash;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isCash ? AppColors.kpiMintBg : AppColors.kpiLavenderBorder,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        method.code,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isCash ? AppColors.success : AppColors.kpiPurpleAccent,
        ),
      ),
    );
  }
}

class CustomerInitialsAvatar extends StatelessWidget {
  const CustomerInitialsAvatar({
    super.key,
    required this.name,
    this.size = 38,
  });

  final String name;
  final double size;

  static const List<(Color bg, Color fg)> _palette = [
    (AppColors.kpiBlueBg, AppColors.primary),
    (AppColors.kpiMintBg, AppColors.success),
    (AppColors.kpiAmberIconBg, AppColors.warning),
    (AppColors.kpiLavenderBorder, AppColors.kpiPurpleAccent),
    (Color(0xFFFEE2E2), AppColors.danger),
  ];

  static String extractInitials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PU';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final hash = trimmed.toLowerCase().codeUnits.fold<int>(
          0,
          (acc, code) => (acc + code) & 0x7fffffff,
        );
    final (bg, fg) = _palette[hash % _palette.length];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: Text(
        extractInitials(trimmed),
        style: TextStyle(
          fontFamily: AppTypography.headingFamily,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
