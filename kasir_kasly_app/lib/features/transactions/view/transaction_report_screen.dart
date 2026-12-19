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

class TransactionReportScreen extends ConsumerStatefulWidget {
  const TransactionReportScreen({super.key, required this.onOpenDrawer});

  final VoidCallback onOpenDrawer;

  @override
  ConsumerState<TransactionReportScreen> createState() =>
      _TransactionReportScreenState();
}

class _TransactionReportScreenState
    extends ConsumerState<TransactionReportScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetailSheet(TransactionModel tx) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TransactionDetailSheet(transaction: tx),
    );
  }

  void _openSortSheet(TransactionSortOrder current) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SortOptionSheet(
        selected: current,
        onSelected: (order) {
          Navigator.of(sheetContext).pop();
          ref
              .read(transactionReportViewModelProvider.notifier)
              .setSortOrder(order);
        },
      ),
    );
  }

  void _handleReset() {
    _searchController.clear();
    ref.read(transactionReportViewModelProvider.notifier).resetFilters();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.extentAfter < 200) {
      ref.read(transactionReportViewModelProvider.notifier).loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transactionReportViewModelProvider);
    final vm = ref.read(transactionReportViewModelProvider.notifier);

    return Column(
      children: [
        KaslyGradientAppBar(
          title: 'Laporan Transaksi',
          subtitle: 'Lihat semua transaksi penjualan',
          centerTitle: true,
          onMenuTap: widget.onOpenDrawer,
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
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 600;
                      final contentMaxWidth =
                          isWide ? 960.0 : constraints.maxWidth;

                      return RefreshIndicator(
                        onRefresh: vm.loadReport,
                        child: NotificationListener<ScrollNotification>(
                          onNotification: _onScrollNotification,
                          child: Center(
                            child: ConstrainedBox(
                              constraints:
                                  BoxConstraints(maxWidth: contentMaxWidth),
                              child: CustomScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                slivers: [
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        8,
                                        16,
                                        8,
                                      ),
                                      child: _TransactionKpiGrid(
                                        summary: state.summary,
                                        period: state.selectedPeriod,
                                        isWide: isWide,
                                      ),
                                    ),
                                  ),
                                  SliverPersistentHeader(
                                    pinned: true,
                                    delegate: _SmartToolbarDelegate(
                                      searchController: _searchController,
                                      state: state,
                                      onSearchChanged: vm.updateSearchQuery,
                                      onClearSearch: () {
                                        _searchController.clear();
                                        vm.updateSearchQuery(
                                          '',
                                          debounce: Duration.zero,
                                        );
                                      },
                                      onPaymentSelected: vm.setPaymentFilter,
                                      onSyncSelected: vm.setSyncFilter,
                                      onSortTap: () =>
                                          _openSortSheet(state.sortOrder),
                                      onReset: _handleReset,
                                    ),
                                  ),
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        10,
                                      ),
                                      child: _SectionListHeader(
                                        totalCount: state.totalMatchedCount,
                                        hasActiveFilters:
                                            state.hasActiveFilters,
                                      ),
                                    ),
                                  ),
                                  if (state.isLoading &&
                                      state.transactions.isEmpty)
                                    const SliverFillRemaining(
                                      hasScrollBody: false,
                                      child: Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(24),
                                          child: CircularProgressIndicator(),
                                        ),
                                      ),
                                    )
                                  else if (state.transactions.isEmpty)
                                    SliverToBoxAdapter(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          24,
                                        ),
                                        child: _EmptyTransactionsCard(
                                          period: state.selectedPeriod,
                                          hasActiveFilters:
                                              state.hasActiveFilters,
                                          errorMessage: state.errorMessage,
                                          onResetFilters: _handleReset,
                                        ),
                                      ),
                                    )
                                  else if (isWide) ...[
                                    SliverToBoxAdapter(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        child: _TransactionSmartTable(
                                          transactions: state.transactions,
                                          onRowTap: _openDetailSheet,
                                        ),
                                      ),
                                    ),
                                    SliverToBoxAdapter(
                                      child: _PaginationFooter(
                                        shownCount: state.transactions.length,
                                        totalCount: state.totalMatchedCount,
                                        hasMore: state.hasMore,
                                        isLoadingMore: state.isLoadingMore,
                                        errorMessage: state.errorMessage,
                                      ),
                                    ),
                                  ] else ...[
                                    SliverPadding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      sliver: SliverList.separated(
                                        itemCount: state.transactions.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 10),
                                        itemBuilder: (context, index) {
                                          final tx = state.transactions[index];
                                          final expanded = state.expandedTxUuids
                                              .contains(tx.clientUuid);
                                          return _TransactionAccordionCard(
                                            transaction: tx,
                                            expanded: expanded,
                                            onToggleExpand: () => vm
                                                .toggleExpanded(tx.clientUuid),
                                            onOpenDetail: () =>
                                                _openDetailSheet(tx),
                                          );
                                        },
                                      ),
                                    ),
                                    SliverToBoxAdapter(
                                      child: _PaginationFooter(
                                        shownCount: state.transactions.length,
                                        totalCount: state.totalMatchedCount,
                                        hasMore: state.hasMore,
                                        isLoadingMore: state.isLoadingMore,
                                        errorMessage: state.errorMessage,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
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
    );
  }
}

class _TransactionKpiGrid extends StatelessWidget {
  const _TransactionKpiGrid({
    required this.summary,
    required this.period,
    required this.isWide,
  });

  final PnlSummaryModel summary;
  final ReportPeriod period;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final cards = [
      KpiPastelCard(
        tone: KpiTone.blue,
        label: 'Total Transaksi',
        value: '${summary.transactionCount}',
        icon: Icons.receipt_long_rounded,
      ),
      KpiPastelCard(
        tone: KpiTone.mint,
        label: 'Total Penjualan',
        value: CurrencyFormatter.formatRupiah(summary.revenue),
        icon: Icons.trending_up_rounded,
      ),
      KpiPastelCard(
        tone: KpiTone.amber,
        label: 'Total Diskon',
        value: CurrencyFormatter.formatRupiah(summary.totalDiscount),
        icon: Icons.local_offer_outlined,
      ),
      KpiPastelCard(
        tone: KpiTone.lavender,
        label: 'Periode',
        value: period.label,
        icon: Icons.calendar_today_outlined,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }
}

class _SmartToolbarDelegate extends SliverPersistentHeaderDelegate {
  const _SmartToolbarDelegate({
    required this.searchController,
    required this.state,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onPaymentSelected,
    required this.onSyncSelected,
    required this.onSortTap,
    required this.onReset,
  });

  final TextEditingController searchController;
  final TransactionReportState state;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<PaymentMethod?> onPaymentSelected;
  final ValueChanged<String?> onSyncSelected;
  final VoidCallback onSortTap;
  final VoidCallback onReset;

  static const double _extent = 116;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  @override
  bool shouldRebuild(covariant _SmartToolbarDelegate oldDelegate) =>
      oldDelegate.state.searchQuery != state.searchQuery ||
      oldDelegate.state.paymentFilter != state.paymentFilter ||
      oldDelegate.state.syncFilter != state.syncFilter ||
      oldDelegate.state.sortOrder != state.sortOrder ||
      oldDelegate.state.hasActiveFilters != state.hasActiveFilters;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isElevated = overlapsContent || shrinkOffset > 0;
    return Container(
      height: _extent,
      decoration: BoxDecoration(
        color: AppColors.canvas,
        border: Border(
          bottom: BorderSide(
            color: isElevated ? AppColors.borderSubtle : Colors.transparent,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SizedBox(
              height: 46,
              child: TextField(
                key: const Key('tx_search_field'),
                controller: searchController,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari #TRX atau pelanggan...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: state.searchQuery.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('tx_search_clear_btn'),
                          tooltip: 'Hapus pencarian',
                          onPressed: onClearSearch,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              children: [
                _ToolbarChip(
                  chipKey: const Key('tx_filter_payment_all'),
                  label: 'Semua Bayar',
                  selected: state.paymentFilter == null,
                  onTap: () => onPaymentSelected(null),
                ),
                const SizedBox(width: 8),
                _ToolbarChip(
                  chipKey: const Key('tx_filter_payment_cash'),
                  label: 'CASH',
                  selected: state.paymentFilter == PaymentMethod.cash,
                  accentColor: AppColors.success,
                  selectedBg: AppColors.kpiMintBg,
                  onTap: () => onPaymentSelected(PaymentMethod.cash),
                ),
                const SizedBox(width: 8),
                _ToolbarChip(
                  chipKey: const Key('tx_filter_payment_ewallet'),
                  label: 'EWALLET',
                  selected: state.paymentFilter == PaymentMethod.ewallet,
                  accentColor: AppColors.kpiPurpleAccent,
                  selectedBg: AppColors.kpiLavenderBorder,
                  onTap: () => onPaymentSelected(PaymentMethod.ewallet),
                ),
                const SizedBox(width: 8),
                _ToolbarChip(
                  chipKey: const Key('tx_filter_sync_pending'),
                  label: 'Pending',
                  selected: state.syncFilter == 'pending',
                  accentColor: AppColors.warning,
                  selectedBg: AppColors.kpiAmberBg,
                  onTap: () => onSyncSelected(
                    state.syncFilter == 'pending' ? null : 'pending',
                  ),
                ),
                const SizedBox(width: 8),
                _ToolbarChip(
                  chipKey: const Key('tx_filter_sync_synced'),
                  label: 'Synced',
                  selected: state.syncFilter == 'synced',
                  accentColor: AppColors.success,
                  selectedBg: AppColors.kpiMintBg,
                  onTap: () => onSyncSelected(
                    state.syncFilter == 'synced' ? null : 'synced',
                  ),
                ),
                const SizedBox(width: 8),
                _ToolbarChip(
                  chipKey: const Key('tx_sort_chip'),
                  label: state.sortOrder.shortLabel,
                  icon: Icons.swap_vert_rounded,
                  selected: state.sortOrder != TransactionSortOrder.newest,
                  onTap: onSortTap,
                ),
                if (state.hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  _ToolbarChip(
                    chipKey: const Key('tx_filter_reset_chip'),
                    label: 'Reset',
                    icon: Icons.refresh_rounded,
                    selected: false,
                    textColor: AppColors.danger,
                    onTap: onReset,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    this.chipKey,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentColor,
    this.selectedBg,
    this.textColor,
  });

  final Key? chipKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? accentColor;
  final Color? selectedBg;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (selectedBg ?? AppColors.primary)
        : AppColors.card;
    final fg = selected
        ? (accentColor ?? Colors.white)
        : (textColor ?? AppColors.textSecondary);
    final borderColor = selected
        ? (accentColor ?? AppColors.primary)
        : AppColors.borderSubtle;

    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
      child: InkWell(
        key: chipKey,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionListHeader extends StatelessWidget {
  const _SectionListHeader({
    required this.totalCount,
    required this.hasActiveFilters,
  });

  final int totalCount;
  final bool hasActiveFilters;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'Daftar Transaksi',
                  style: AppTypography.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$totalCount',
                  style: const TextStyle(
                    fontFamily: AppTypography.headingFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasActiveFilters) ...[
          const SizedBox(width: 8),
          const Text(
            'Terfilter',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _TransactionAccordionCard extends StatelessWidget {
  const _TransactionAccordionCard({
    required this.transaction,
    required this.expanded,
    required this.onToggleExpand,
    required this.onOpenDetail,
  });

  final TransactionModel transaction;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final totalQty = transaction.items.fold<int>(0, (s, i) => s + i.qty);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);

    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: expanded ? AppColors.primarySoft : AppColors.borderSubtle,
        ),
      ),
      child: InkWell(
        key: Key('tx_card_${transaction.clientUuid}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onToggleExpand,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomerInitialsAvatar(name: transaction.customerName),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.customerName,
                          style: AppTypography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          transaction.receiptCode,
                          style: const TextStyle(
                            fontFamily: AppTypography.headingFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                            fontFeatures: AppTypography.tabular,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${DateFormatter.formatDateTime(transaction.createdAt)} · $totalQty item',
                      style: AppTypography.cardCaption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.formatRupiah(transaction.total),
                    style: AppTypography.cardPrice.copyWith(fontSize: 15),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: duration,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: !expanded
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (transaction.items.isNotEmpty) ...[
                                    ...transaction.items.take(3).map(
                                          (item) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${item.qty}× ${item.productNameSnapshot}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  CurrencyFormatter
                                                      .formatRupiah(
                                                    item.lineSubtotal,
                                                  ),
                                                  style:
                                                      AppTypography.cardCaption,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    if (transaction.items.length > 3)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 6),
                                        child: Text(
                                          '+${transaction.items.length - 3} item lainnya',
                                          style: AppTypography.cardCaption,
                                        ),
                                      ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 6),
                                      child: Divider(
                                        height: 1,
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ],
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
                                    value: CurrencyFormatter.formatRupiah(
                                      transaction.tax,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                key: Key(
                                  'tx_detail_btn_${transaction.clientUuid}',
                                ),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  foregroundColor: AppColors.primary,
                                ),
                                onPressed: onOpenDetail,
                                icon: const Icon(
                                  Icons.receipt_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Lihat Struk Lengkap',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionSmartTable extends StatelessWidget {
  const _TransactionSmartTable({
    required this.transactions,
    required this.onRowTap,
  });

  final List<TransactionModel> transactions;
  final ValueChanged<TransactionModel> onRowTap;

  static const TextStyle _headerStyle = TextStyle(
    fontFamily: AppTypography.headingFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    letterSpacing: 0.5,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tx_smart_table'),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.canvas,
            child: const Row(
              children: [
                Expanded(flex: 2, child: Text('ORDER', style: _headerStyle)),
                Expanded(
                  flex: 3,
                  child: Text('PELANGGAN', style: _headerStyle),
                ),
                Expanded(flex: 2, child: Text('TANGGAL', style: _headerStyle)),
                SizedBox(
                  width: 88,
                  child: Text('BAYAR', style: _headerStyle),
                ),
                SizedBox(
                  width: 92,
                  child: Text('SYNC', style: _headerStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'TOTAL',
                    textAlign: TextAlign.end,
                    style: _headerStyle,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
            _SmartTableRow(
              transaction: transactions[i],
              onTap: () => onRowTap(transactions[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _SmartTableRow extends StatelessWidget {
  const _SmartTableRow({
    required this.transaction,
    required this.onTap,
  });

  final TransactionModel transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      child: InkWell(
        key: Key('tx_row_${transaction.clientUuid}'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    transaction.receiptCode,
                    style: const TextStyle(
                      fontFamily: AppTypography.headingFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontFeatures: AppTypography.tabular,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      CustomerInitialsAvatar(
                        name: transaction.customerName,
                        size: 32,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          transaction.customerName,
                          style: AppTypography.cardTitle.copyWith(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    DateFormatter.formatDateTime(transaction.createdAt),
                    style: AppTypography.cardCaption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(
                  width: 88,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PaymentMethodBadge(
                      method: transaction.paymentMethod,
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SyncStatusPill(syncStatus: transaction.syncStatus),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    CurrencyFormatter.formatRupiah(transaction.total),
                    textAlign: TextAlign.end,
                    style: AppTypography.priceTabular.copyWith(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.shownCount,
    required this.totalCount,
    required this.hasMore,
    required this.isLoadingMore,
    this.errorMessage,
  });

  final int shownCount;
  final int totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        children: [
          if (isLoadingMore)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                errorMessage!,
                style: const TextStyle(fontSize: 12, color: AppColors.danger),
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!hasMore && !isLoadingMore) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  'Menampilkan $shownCount dari $totalCount transaksi',
                  key: const Key('tx_pagination_footer'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardCaption.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SortOptionSheet extends StatelessWidget {
  const _SortOptionSheet({
    required this.selected,
    required this.onSelected,
  });

  final TransactionSortOrder selected;
  final ValueChanged<TransactionSortOrder> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              const SizedBox(height: 14),
              Text(
                'Urutkan Transaksi',
                style: AppTypography.cardTitle.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              for (final order in TransactionSortOrder.values)
                Material(
                  color: Colors.transparent,
                  child: ListTile(
                    key: Key('sort_option_${order.name}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      order == selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: order == selected
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    title: Text(
                      order.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: order == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: order == selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                    onTap: () => onSelected(order),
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
    required this.hasActiveFilters,
    required this.onResetFilters,
    this.errorMessage,
  });

  final ReportPeriod period;
  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final title = errorMessage != null
        ? errorMessage!
        : (hasActiveFilters
            ? 'Tidak ada transaksi yang cocok'
            : 'Belum ada transaksi');
    final subtitle = errorMessage != null
        ? 'Tarik ke bawah untuk mencoba memuat ulang.'
        : (hasActiveFilters
            ? 'Coba ubah kata kunci pencarian atau hapus filter yang aktif.'
            : 'Belum ada penjualan tercatat pada periode ${period.label}.');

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
            child: Icon(
              hasActiveFilters
                  ? Icons.filter_alt_off_outlined
                  : Icons.receipt_long_outlined,
              size: 26,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTypography.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.body,
            textAlign: TextAlign.center,
          ),
          if (hasActiveFilters && errorMessage == null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('tx_empty_reset_btn'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primarySoft),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onResetFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(
                'Reset Filter',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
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
                      CustomerInitialsAvatar(
                        name: transaction.customerName,
                        size: 28,
                      ),
                      const SizedBox(width: 8),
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
