import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/pnl_summary_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/transaction_repository.dart';

class TransactionReportState {
  const TransactionReportState({
    this.selectedPeriod = ReportPeriod.all,
    this.transactions = const [],
    this.summary = const PnlSummaryModel.empty(ReportPeriod.all),
    this.isLoading = false,
    this.errorMessage,
  });

  final ReportPeriod selectedPeriod;
  final List<TransactionModel> transactions;
  final PnlSummaryModel summary;
  final bool isLoading;
  final String? errorMessage;

  TransactionReportState copyWith({
    ReportPeriod? selectedPeriod,
    List<TransactionModel>? transactions,
    PnlSummaryModel? summary,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionReportState(
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      transactions: transactions ?? this.transactions,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TransactionReportViewModel extends Notifier<TransactionReportState> {
  @override
  TransactionReportState build() {
    Future.microtask(loadReport);
    return const TransactionReportState(isLoading: true);
  }

  TransactionRepository get _repo => ref.read(transactionRepositoryProvider);

  Future<void> loadReport({DateTime? now}) async {
    final period = state.selectedPeriod;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _repo.getTransactions(period: period, now: now),
        _repo.getPnlSummary(period: period, now: now),
      ]);
      state = state.copyWith(
        transactions: results[0] as List<TransactionModel>,
        summary: results[1] as PnlSummaryModel,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat laporan transaksi: $e',
      );
    }
  }

  Future<void> selectPeriod(ReportPeriod period, {DateTime? now}) async {
    if (state.selectedPeriod == period && !state.isLoading) return;
    state = state.copyWith(selectedPeriod: period, clearError: true);
    await loadReport(now: now);
  }
}

final transactionReportViewModelProvider =
    NotifierProvider<TransactionReportViewModel, TransactionReportState>(
  TransactionReportViewModel.new,
);
