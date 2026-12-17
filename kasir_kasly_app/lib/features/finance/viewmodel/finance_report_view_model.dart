import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../data/models/pnl_summary_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/transaction_repository.dart';

class FinanceReportState {
  const FinanceReportState({
    this.selectedPeriod = ReportPeriod.all,
    this.summary = const PnlSummaryModel.empty(ReportPeriod.all),
    this.isLoading = false,
    this.errorMessage,
  });

  final ReportPeriod selectedPeriod;
  final PnlSummaryModel summary;
  final bool isLoading;
  final String? errorMessage;

  String activePeriodRangeLabel({DateTime? now}) {
    final range = selectedPeriod.resolveRange(now: now);
    if (range.isBounded) {
      return DateFormatter.formatDateRange(range.start!, range.endInclusive!);
    }
    if (summary.earliestTransactionAt != null &&
        summary.latestTransactionAt != null) {
      return DateFormatter.formatDateRange(
        summary.earliestTransactionAt!,
        summary.latestTransactionAt!,
      );
    }
    return 'Semua Waktu';
  }

  FinanceReportState copyWith({
    ReportPeriod? selectedPeriod,
    PnlSummaryModel? summary,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FinanceReportState(
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class FinanceReportViewModel extends Notifier<FinanceReportState> {
  @override
  FinanceReportState build() {
    Future.microtask(loadReport);
    return const FinanceReportState(isLoading: true);
  }

  TransactionRepository get _repo => ref.read(transactionRepositoryProvider);

  Future<void> loadReport({DateTime? now}) async {
    final period = state.selectedPeriod;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final summary = await _repo.getPnlSummary(period: period, now: now);
      state = state.copyWith(summary: summary, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat laporan keuangan: $e',
      );
    }
  }

  Future<void> selectPeriod(ReportPeriod period, {DateTime? now}) async {
    if (state.selectedPeriod == period && !state.isLoading) return;
    state = state.copyWith(selectedPeriod: period, clearError: true);
    await loadReport(now: now);
  }
}

final financeReportViewModelProvider =
    NotifierProvider<FinanceReportViewModel, FinanceReportState>(
  FinanceReportViewModel.new,
);
