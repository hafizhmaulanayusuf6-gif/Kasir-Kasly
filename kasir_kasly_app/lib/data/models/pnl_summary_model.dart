import 'transaction_model.dart';

class PnlSummaryModel {
  const PnlSummaryModel({
    required this.period,
    required this.revenue,
    required this.totalCogs,
    required this.totalDiscount,
    required this.totalTax,
    required this.transactionCount,
    required this.totalItemsSold,
    this.earliestTransactionAt,
    this.latestTransactionAt,
  });

  const PnlSummaryModel.empty(this.period)
      : revenue = 0,
        totalCogs = 0,
        totalDiscount = 0,
        totalTax = 0,
        transactionCount = 0,
        totalItemsSold = 0,
        earliestTransactionAt = null,
        latestTransactionAt = null;

  final ReportPeriod period;
  final int revenue;
  final int totalCogs;
  final int totalDiscount;
  final int totalTax;
  final int transactionCount;
  final int totalItemsSold;
  final DateTime? earliestTransactionAt;
  final DateTime? latestTransactionAt;

  int get grossProfit => revenue - totalCogs;

  double get grossMarginPercent =>
      revenue == 0 ? 0.0 : (grossProfit / revenue) * 100;

  int get discountAndTax => totalDiscount + totalTax;

  int get netProfit => grossProfit - discountAndTax;

  double get netMarginPercent =>
      revenue == 0 ? 0.0 : (netProfit / revenue) * 100;

  int get averageTransaction =>
      transactionCount == 0 ? 0 : (revenue / transactionCount).round();
}
