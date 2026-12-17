import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/pnl_summary_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../navigation/view/kasly_app_bar.dart';
import '../../navigation/view/report_widgets.dart';
import '../viewmodel/transaction_report_view_model.dart';

class TransactionReportScreen extends ConsumerWidget {
  const TransactionReportScreen({super.key, required this.onOpenDrawer});

  final VoidCallback onOpenDrawer;

  void _openDetailSheet(BuildContext context, TransactionModel tx) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TransactionDetailSheet(transaction: tx),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionReportViewModelProvider);
    final vm = ref.read(transactionReportViewModelProvider.notifier);

    return Column(
      children: [
        KaslyGradientAppBar(
          title: 'Laporan Transaksi',
          subtitle: 'Lihat semua transaksi penjualan',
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
                  child: state.isLoading && state.transactions.isEmpty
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
                                  child: ListView.builder(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      10,
                                      16,
                                      24,
                                    ),
                                    itemCount: state.transactions.isEmpty
                                        ? 2
                                        : state.transactions.length + 1,
                                    itemBuilder: (context, index) {
                                      if (index == 0) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 14,
                                          ),
                                          child: _TransactionKpiGrid(
                                            summary: state.summary,
                                            period: state.selectedPeriod,
                                          ),
                                        );
                                      }
                                      if (state.transactions.isEmpty) {
                                        return _EmptyTransactionsCard(
                                          period: state.selectedPeriod,
                                          errorMessage: state.errorMessage,
                                        );
                                      }
                                      final tx = state.transactions[index - 1];
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: _TransactionReceiptCard(
                                          transaction: tx,
                                          onTap: () =>
                                              _openDetailSheet(context, tx),
                                        ),
                                      );
                                    },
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

class _TransactionKpiGrid extends StatelessWidget {
  const _TransactionKpiGrid({
    required this.summary,
    required this.period,
  });

  final PnlSummaryModel summary;
  final ReportPeriod period;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.blue,
                label: 'Total Transaksi',
                value: '${summary.transactionCount}',
                icon: Icons.receipt_long_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.mint,
                label: 'Total Penjualan',
                value: CurrencyFormatter.formatRupiah(summary.revenue),
                icon: Icons.trending_up_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.amber,
                label: 'Total Diskon',
                value: CurrencyFormatter.formatRupiah(summary.totalDiscount),
                icon: Icons.local_offer_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiPastelCard(
                tone: KpiTone.lavender,
                label: 'Periode',
                value: period.label,
                icon: Icons.calendar_today_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TransactionReceiptCard extends StatelessWidget {
  const _TransactionReceiptCard({
    required this.transaction,
    required this.onTap,
  });

  final TransactionModel transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('tx_card_${transaction.clientUuid}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.receiptCode,
                          style: AppTypography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormatter.formatDateTime(transaction.createdAt),
                          style: AppTypography.cardCaption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PaymentMethodBadge(method: transaction.paymentMethod),
                      const SizedBox(height: 4),
                      SyncStatusPill(syncStatus: transaction.syncStatus),
                    ],
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: Color(0xFFF1F5F9)),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      transaction.customerName,
                      style: AppTypography.body.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${transaction.items.fold<int>(0, (s, i) => s + i.qty)} item',
                    style: AppTypography.cardCaption,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _ReceiptAmountRow(
                      label: 'Subtotal',
                      value: CurrencyFormatter.formatRupiah(
                        transaction.subtotal,
                      ),
                    ),
                    if (transaction.discount > 0) ...[
                      const SizedBox(height: 6),
                      _ReceiptAmountRow(
                        label: 'Diskon',
                        value: CurrencyFormatter.formatRupiah(
                          -transaction.discount,
                        ),
                        valueColor: AppColors.danger,
                      ),
                    ],
                    const SizedBox(height: 6),
                    _ReceiptAmountRow(
                      label: 'Pajak',
                      value: CurrencyFormatter.formatRupiah(transaction.tax),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: AppColors.borderSubtle),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatRupiah(transaction.total),
                          style: AppTypography.cardPrice.copyWith(fontSize: 15),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptAmountRow extends StatelessWidget {
  const _ReceiptAmountRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.headingFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}

class _EmptyTransactionsCard extends StatelessWidget {
  const _EmptyTransactionsCard({
    required this.period,
    this.errorMessage,
  });

  final ReportPeriod period;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.kpiBlueBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 26,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage ?? 'Belum ada transaksi',
            style: AppTypography.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            errorMessage != null
                ? 'Tarik ke bawah untuk mencoba memuat ulang.'
                : 'Belum ada penjualan tercatat pada periode ${period.label}.',
            style: AppTypography.body,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TransactionDetailSheet extends StatelessWidget {
  const _TransactionDetailSheet({required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderInput,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.receiptCode,
                          style: AppTypography.cardTitle.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormatter.formatDateTime(transaction.createdAt),
                          style: AppTypography.cardCaption,
                        ),
                      ],
                    ),
                  ),
                  PaymentMethodBadge(method: transaction.paymentMethod),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Tutup detail transaksi',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        transaction.customerName,
                        style: AppTypography.body,
                      ),
                    ],
                  ),
                  SyncStatusPill(syncStatus: transaction.syncStatus),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.borderSubtle),
              ),
              const Text(
                'Item Dibeli',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: transaction.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = transaction.items[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productNameSnapshot,
                                  style: AppTypography.cardTitle
                                      .copyWith(fontSize: 13),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.qty} × ${CurrencyFormatter.formatRupiah(item.unitSellPrice)}',
                                  style: AppTypography.cardCaption,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            CurrencyFormatter.formatRupiah(item.lineSubtotal),
                            style: AppTypography.priceTabular
                                .copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    _ReceiptAmountRow(
                      label: 'Subtotal',
                      value: CurrencyFormatter.formatRupiah(
                        transaction.subtotal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _ReceiptAmountRow(
                      label: 'Diskon',
                      value: CurrencyFormatter.formatRupiah(
                        -transaction.discount,
                      ),
                      valueColor: transaction.discount > 0
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                    const SizedBox(height: 6),
                    _ReceiptAmountRow(
                      label: 'Pajak',
                      value: CurrencyFormatter.formatRupiah(transaction.tax),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: AppColors.borderSubtle),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Bayar',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatRupiah(transaction.total),
                          style: AppTypography.cardPrice.copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
