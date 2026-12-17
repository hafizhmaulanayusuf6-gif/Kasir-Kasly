import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/pnl_summary_model.dart';
import '../../navigation/view/kasly_app_bar.dart';
import '../../navigation/view/report_widgets.dart';
import '../viewmodel/finance_report_view_model.dart';

class FinanceReportScreen extends ConsumerWidget {
  const FinanceReportScreen({super.key, required this.onOpenDrawer});

  final VoidCallback onOpenDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(financeReportViewModelProvider);
    final vm = ref.read(financeReportViewModelProvider.notifier);

    return Column(
      children: [
        KaslyGradientAppBar(
          title: 'Laporan Keuangan',
          subtitle: 'Analisis keuangan bisnis Anda',
          centerTitle: true,
          onMenuTap: onOpenDrawer,
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 10),
                PeriodFilterBar(
                  selected: state.selectedPeriod,
                  onSelected: vm.selectPeriod,
                ),
                Expanded(
                  child: state.isLoading && state.summary.transactionCount == 0
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: vm.loadReport,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Center(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: constraints.maxWidth > 600
                                        ? 600
                                        : constraints.maxWidth,
                                  ),
                                  child: ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      10,
                                      16,
                                      24,
                                    ),
                                    children: [
                                      if (state.errorMessage != null) ...[
                                        _FinanceErrorBanner(
                                          message: state.errorMessage!,
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      _ProfitAndLossCard(
                                        summary: state.summary,
                                      ),
                                      const SizedBox(height: 18),
                                      const Text(
                                        'Metrik Penting',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 10),
                                      _FinanceMetricsGrid(
                                        summary: state.summary,
                                      ),
                                      const SizedBox(height: 18),
                                      const Text(
                                        'Ringkasan',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 10),
                                      _FinanceSummaryCard(
                                        periodRange:
                                            state.activePeriodRangeLabel(),
                                        periodLabel: state.selectedPeriod.label,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfitAndLossCard extends StatelessWidget {
  const _ProfitAndLossCard({required this.summary});

  final PnlSummaryModel summary;

  String _formatPercent(double value) => '${value.toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    final netColor =
        summary.netProfit < 0 ? AppColors.danger : AppColors.success;

    return Container(
      key: const Key('pnl_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.pnlGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.kpiMintBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Laporan Keuangan (P&L)',
            style: TextStyle(
              fontFamily: AppTypography.headingFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.pnlTitleGreen,
            ),
          ),
          const SizedBox(height: 14),
          _PnlLineRow(
            label: 'Pendapatan Penjualan',
            value: CurrencyFormatter.formatRupiah(summary.revenue),
            valueColor: AppColors.textPrimary,
          ),
          const SizedBox(height: 10),
          _PnlLineRow(
            label: 'Harga Pokok Penjualan (HPP)',
            value: CurrencyFormatter.formatRupiah(-summary.totalCogs),
            valueColor: AppColors.danger,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.pnlDividerSoft),
          ),
          _PnlHighlightRow(
            label: 'Laba Kotor',
            marginText: _formatPercent(summary.grossMarginPercent),
            value: CurrencyFormatter.formatRupiah(summary.grossProfit),
            accentColor: AppColors.primary,
            valueStyle: AppTypography.cardPrice.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 10),
          _PnlLineRow(
            label: 'Diskon + Pajak',
            value: CurrencyFormatter.formatRupiah(-summary.discountAndTax),
            valueColor: AppColors.danger,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.kpiMintBorder),
          ),
          _PnlHighlightRow(
            label: 'LABA BERSIH',
            marginText: _formatPercent(summary.netMarginPercent),
            value: CurrencyFormatter.formatRupiah(summary.netProfit),
            accentColor: netColor,
            labelStyle: const TextStyle(
              fontFamily: AppTypography.headingFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            valueStyle: AppTypography.pnlNetProfit.copyWith(color: netColor),
          ),
        ],
      ),
    );
  }
}

class _PnlLineRow extends StatelessWidget {
  const _PnlLineRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.headingFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}

class _PnlHighlightRow extends StatelessWidget {
  const _PnlHighlightRow({
    required this.label,
    required this.marginText,
    required this.value,
    required this.accentColor,
    required this.valueStyle,
    this.labelStyle,
  });

  final String label;
  final String marginText;
  final String value;
  final Color accentColor;
  final TextStyle valueStyle;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: labelStyle ??
                    const TextStyle(
                      fontFamily: AppTypography.headingFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'Margin $marginText',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: valueStyle),
          ),
        ),
      ],
    );
  }
}

class _FinanceMetricsGrid extends StatelessWidget {
  const _FinanceMetricsGrid({required this.summary});

  final PnlSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.blue,
                label: 'Transaksi',
                value: '${summary.transactionCount}',
                icon: Icons.receipt_long_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.amber,
                label: 'Item Terjual',
                value: '${summary.totalItemsSold}',
                icon: Icons.shopping_bag_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.mint,
                label: 'Rata-rata Transaksi',
                value: CurrencyFormatter.formatRupiah(
                  summary.averageTransaction,
                ),
                icon: Icons.analytics_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.lavender,
                label: 'Total Diskon',
                value: CurrencyFormatter.formatRupiah(summary.totalDiscount),
                icon: Icons.local_offer_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FinanceSummaryCard extends StatelessWidget {
  const _FinanceSummaryCard({
    required this.periodRange,
    required this.periodLabel,
  });

  final String periodRange;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Periode Aktif',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$periodLabel ($periodRange)',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Basis Perhitungan HPP',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              SizedBox(width: 8),
              Text(
                'Snapshot SQLite Lokal',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FinanceErrorBanner extends StatelessWidget {
  const _FinanceErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.danger,
        ),
      ),
    );
  }
}
