import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local/app_database.dart';
import '../local/daos/sync_outbox_dao.dart';
import '../local/daos/transaction_dao.dart';
import '../models/pnl_summary_model.dart';
import '../models/transaction_model.dart';

abstract class TransactionRepository {
  Future<void> checkoutAtomic(TransactionModel transaction);
  Future<List<TransactionModel>> getTransactions({
    required ReportPeriod period,
    DateTime? now,
  });
  Future<TransactionPageResult> getTransactionsPage(
    TransactionQueryFilter filter, {
    DateTime? now,
  });
  Future<PnlSummaryModel> getPnlSummary({
    required ReportPeriod period,
    DateTime? now,
  });
  Future<int> getPendingOutboxCount();
}

class LocalTransactionRepository implements TransactionRepository {
  LocalTransactionRepository(this._txDao, this._outboxDao);

  final TransactionDao _txDao;
  final SyncOutboxDao _outboxDao;

  @override
  Future<void> checkoutAtomic(TransactionModel transaction) {
    return _txDao.createTransactionAtomic(transaction);
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    required ReportPeriod period,
    DateTime? now,
  }) {
    return _txDao.getTransactionsByPeriod(period, now: now);
  }

  @override
  Future<TransactionPageResult> getTransactionsPage(
    TransactionQueryFilter filter, {
    DateTime? now,
  }) {
    return _txDao.getTransactionsPage(filter, now: now);
  }

  @override
  Future<PnlSummaryModel> getPnlSummary({
    required ReportPeriod period,
    DateTime? now,
  }) {
    return _txDao.getPnlSummaryByPeriod(period, now: now);
  }

  @override
  Future<int> getPendingOutboxCount() {
    return _outboxDao.countPending();
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final db = AppDatabase.instance;
  return LocalTransactionRepository(TransactionDao(db), SyncOutboxDao(db));
});

final pendingOutboxCountProvider = FutureProvider<int>((ref) {
  return ref.watch(transactionRepositoryProvider).getPendingOutboxCount();
});
