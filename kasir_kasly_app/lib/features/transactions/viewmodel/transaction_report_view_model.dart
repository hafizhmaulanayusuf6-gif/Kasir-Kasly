import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_formatter.dart';
import '../../../data/models/pnl_summary_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/transaction_repository.dart';

class TransactionReportState {
  const TransactionReportState({
    this.selectedPeriod = ReportPeriod.all,
    this.searchQuery = '',
    this.paymentFilter,
    this.syncFilter,
    this.sortOrder = TransactionSortOrder.newest,
    this.transactions = const [],
    this.totalMatchedCount = 0,
    this.hasMore = false,
    this.expandedTxUuids = const {},
    this.summary = const PnlSummaryModel.empty(ReportPeriod.all),
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  static const int pageSize = 25;

  final ReportPeriod selectedPeriod;
  final String searchQuery;
  final PaymentMethod? paymentFilter;
  final String? syncFilter;
  final TransactionSortOrder sortOrder;
  final List<TransactionModel> transactions;
  final int totalMatchedCount;
  final bool hasMore;
  final Set<String> expandedTxUuids;
  final PnlSummaryModel summary;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      paymentFilter != null ||
      syncFilter != null ||
      sortOrder != TransactionSortOrder.newest;

  TransactionQueryFilter toQueryFilter({int offset = 0}) =>
      TransactionQueryFilter(
        period: selectedPeriod,
        searchQuery: searchQuery,
        paymentMethod: paymentFilter,
        syncStatus: syncFilter,
        sortOrder: sortOrder,
        limit: pageSize,
        offset: offset,
      );

  TransactionReportState copyWith({
    ReportPeriod? selectedPeriod,
    String? searchQuery,
    PaymentMethod? paymentFilter,
    bool clearPaymentFilter = false,
    String? syncFilter,
    bool clearSyncFilter = false,
    TransactionSortOrder? sortOrder,
    List<TransactionModel>? transactions,
    int? totalMatchedCount,
    bool? hasMore,
    Set<String>? expandedTxUuids,
    PnlSummaryModel? summary,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionReportState(
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      searchQuery: searchQuery ?? this.searchQuery,
      paymentFilter:
          clearPaymentFilter ? null : (paymentFilter ?? this.paymentFilter),
      syncFilter: clearSyncFilter ? null : (syncFilter ?? this.syncFilter),
      sortOrder: sortOrder ?? this.sortOrder,
      transactions: transactions ?? this.transactions,
      totalMatchedCount: totalMatchedCount ?? this.totalMatchedCount,
      hasMore: hasMore ?? this.hasMore,
      expandedTxUuids: expandedTxUuids ?? this.expandedTxUuids,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TransactionReportViewModel extends Notifier<TransactionReportState> {
  Timer? _searchDebounce;
  int _requestId = 0;

  @override
  TransactionReportState build() {
    ref.onDispose(() => _searchDebounce?.cancel());
    Future.microtask(() {
      if (_requestId == 0) {
        loadReport();
      }
    });
    return const TransactionReportState(isLoading: true);
  }

  TransactionRepository get _repo => ref.read(transactionRepositoryProvider);

  Future<void> loadReport({DateTime? now, bool refreshSummary = true}) async {
    final requestId = ++_requestId;
    final filter = state.toQueryFilter(offset: 0);
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final pageFuture = _repo.getTransactionsPage(filter, now: now);
      final summaryFuture = refreshSummary
          ? _repo.getPnlSummary(period: filter.period, now: now)
          : Future.value(state.summary);
      final results = await Future.wait([pageFuture, summaryFuture]);
      if (requestId != _requestId) return;

      final page = results[0] as TransactionPageResult;
      final summary = results[1] as PnlSummaryModel;
      final visibleUuids = page.items.map((tx) => tx.clientUuid).toSet();

      state = state.copyWith(
        transactions: page.items,
        totalMatchedCount: page.totalMatchedCount,
        hasMore: page.hasMore,
        summary: summary,
        expandedTxUuids: state.expandedTxUuids.intersection(visibleUuids),
        isLoading: false,
      );
    } catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: friendlyErrorMessage(e),
      );
    }
  }

  Future<void> loadMore({DateTime? now}) async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final requestId = _requestId;
    final filter = state.toQueryFilter(offset: state.transactions.length);
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await _repo.getTransactionsPage(filter, now: now);
      if (requestId != _requestId) return;
      state = state.copyWith(
        transactions: [...state.transactions, ...page.items],
        totalMatchedCount: page.totalMatchedCount,
        hasMore: page.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      if (requestId != _requestId) return;
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: friendlyErrorMessage(e),
      );
    }
  }

  Future<void> selectPeriod(ReportPeriod period, {DateTime? now}) async {
    if (state.selectedPeriod == period && !state.isLoading) return;
    _searchDebounce?.cancel();
    state = state.copyWith(selectedPeriod: period, clearError: true);
    await loadReport(now: now, refreshSummary: true);
  }

  void updateSearchQuery(
    String query, {
    Duration debounce = const Duration(milliseconds: 220),
    DateTime? now,
  }) {
    _searchDebounce?.cancel();
    state = state.copyWith(searchQuery: query, clearError: true);
    if (debounce <= Duration.zero) {
      loadReport(now: now, refreshSummary: false);
      return;
    }
    _searchDebounce = Timer(
      debounce,
      () => loadReport(now: now, refreshSummary: false),
    );
  }

  Future<void> setPaymentFilter(PaymentMethod? method, {DateTime? now}) async {
    if (state.paymentFilter == method) return;
    state = method == null
        ? state.copyWith(clearPaymentFilter: true, clearError: true)
        : state.copyWith(paymentFilter: method, clearError: true);
    await loadReport(now: now, refreshSummary: false);
  }

  Future<void> setSyncFilter(String? status, {DateTime? now}) async {
    if (state.syncFilter == status) return;
    state = status == null
        ? state.copyWith(clearSyncFilter: true, clearError: true)
        : state.copyWith(syncFilter: status, clearError: true);
    await loadReport(now: now, refreshSummary: false);
  }

  Future<void> setSortOrder(
    TransactionSortOrder order, {
    DateTime? now,
  }) async {
    if (state.sortOrder == order) return;
    state = state.copyWith(sortOrder: order, clearError: true);
    await loadReport(now: now, refreshSummary: false);
  }

  Future<void> resetFilters({DateTime? now}) async {
    _searchDebounce?.cancel();
    state = state.copyWith(
      searchQuery: '',
      clearPaymentFilter: true,
      clearSyncFilter: true,
      sortOrder: TransactionSortOrder.newest,
      clearError: true,
    );
    await loadReport(now: now, refreshSummary: false);
  }

  void toggleExpanded(String clientUuid) {
    final next = Set<String>.from(state.expandedTxUuids);
    if (!next.add(clientUuid)) {
      next.remove(clientUuid);
    }
    state = state.copyWith(expandedTxUuids: next);
  }
}

final transactionReportViewModelProvider =
    NotifierProvider<TransactionReportViewModel, TransactionReportState>(
  TransactionReportViewModel.new,
);
