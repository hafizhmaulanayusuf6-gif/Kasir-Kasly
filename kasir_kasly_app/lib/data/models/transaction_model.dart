enum ReportPeriod {
  all('Semua'),
  today('Hari Ini'),
  thisWeek('Minggu Ini'),
  thisMonth('Bulan Ini');

  const ReportPeriod(this.label);

  final String label;

  ReportDateRange resolveRange({DateTime? now}) {
    final local = (now ?? DateTime.now()).toLocal();
    return switch (this) {
      ReportPeriod.all => const ReportDateRange(),
      ReportPeriod.today => ReportDateRange(
          start: DateTime(local.year, local.month, local.day),
          endExclusive: DateTime(local.year, local.month, local.day + 1),
        ),
      ReportPeriod.thisWeek => () {
          final daysFromMonday = local.weekday - DateTime.monday;
          final monday = DateTime(
            local.year,
            local.month,
            local.day - daysFromMonday,
          );
          return ReportDateRange(
            start: monday,
            endExclusive: DateTime(monday.year, monday.month, monday.day + 7),
          );
        }(),
      ReportPeriod.thisMonth => ReportDateRange(
          start: DateTime(local.year, local.month, 1),
          endExclusive: DateTime(local.year, local.month + 1, 1),
        ),
    };
  }
}

class ReportDateRange {
  const ReportDateRange({this.start, this.endExclusive});

  final DateTime? start;
  final DateTime? endExclusive;

  bool get isBounded => start != null && endExclusive != null;

  DateTime? get endInclusive =>
      endExclusive?.subtract(const Duration(milliseconds: 1));

  bool contains(DateTime timestamp) {
    if (!isBounded) return true;
    final local = timestamp.toLocal();
    return !local.isBefore(start!) && local.isBefore(endExclusive!);
  }
}

enum TransactionSortOrder {
  newest('Terbaru', 'Terbaru', 'created_at DESC'),
  highestTotal('Tertinggi', 'Total Tertinggi', 'total DESC, created_at DESC'),
  lowestTotal('Terendah', 'Total Terendah', 'total ASC, created_at DESC');

  const TransactionSortOrder(this.shortLabel, this.label, this.orderBySql);

  final String shortLabel;
  final String label;
  final String orderBySql;
}

class TransactionQueryFilter {
  const TransactionQueryFilter({
    this.period = ReportPeriod.all,
    this.searchQuery = '',
    this.paymentMethod,
    this.syncStatus,
    this.sortOrder = TransactionSortOrder.newest,
    this.limit = 25,
    this.offset = 0,
  });

  final ReportPeriod period;
  final String searchQuery;
  final PaymentMethod? paymentMethod;
  final String? syncStatus;
  final TransactionSortOrder sortOrder;
  final int limit;
  final int offset;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      paymentMethod != null ||
      syncStatus != null ||
      sortOrder != TransactionSortOrder.newest;

  TransactionQueryFilter copyWith({
    ReportPeriod? period,
    String? searchQuery,
    PaymentMethod? paymentMethod,
    bool clearPaymentMethod = false,
    String? syncStatus,
    bool clearSyncStatus = false,
    TransactionSortOrder? sortOrder,
    int? limit,
    int? offset,
  }) {
    return TransactionQueryFilter(
      period: period ?? this.period,
      searchQuery: searchQuery ?? this.searchQuery,
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      syncStatus: clearSyncStatus ? null : (syncStatus ?? this.syncStatus),
      sortOrder: sortOrder ?? this.sortOrder,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }
}

class TransactionPageResult {
  const TransactionPageResult({
    required this.items,
    required this.totalMatchedCount,
    required this.hasMore,
  });

  final List<TransactionModel> items;
  final int totalMatchedCount;
  final bool hasMore;
}

enum PaymentMethod {
  cash('CASH', 'CASH (Tunai)'),
  ewallet('EWALLET', 'EWALLET (QRIS)');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;

  static PaymentMethod fromCode(String code) => switch (code.toUpperCase()) {
        'EWALLET' => PaymentMethod.ewallet,
        _ => PaymentMethod.cash,
      };
}

class TransactionItemModel {
  const TransactionItemModel({
    required this.id,
    required this.transactionUuid,
    required this.productId,
    required this.productNameSnapshot,
    required this.qty,
    required this.unitSellPrice,
    required this.unitCostPrice,
  });

  final String id;
  final String transactionUuid;
  final String productId;
  final String productNameSnapshot;
  final int qty;
  final int unitSellPrice;
  final int unitCostPrice;

  int get lineSubtotal => qty * unitSellPrice;
  int get lineCogs => qty * unitCostPrice;

  Map<String, Object?> toMap() => {
        'id': id,
        'transaction_uuid': transactionUuid,
        'product_id': productId,
        'product_name_snapshot': productNameSnapshot,
        'qty': qty,
        'unit_sell_price': unitSellPrice,
        'unit_cost_price': unitCostPrice,
      };

  factory TransactionItemModel.fromMap(Map<String, Object?> map) =>
      TransactionItemModel(
        id: map['id']! as String,
        transactionUuid: map['transaction_uuid']! as String,
        productId: map['product_id']! as String,
        productNameSnapshot: map['product_name_snapshot']! as String,
        qty: map['qty']! as int,
        unitSellPrice: map['unit_sell_price']! as int,
        unitCostPrice: map['unit_cost_price']! as int,
      );
}

class TransactionModel {
  const TransactionModel({
    required this.clientUuid,
    required this.receiptCode,
    required this.customerName,
    required this.paymentMethod,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.totalCogs,
    required this.grossProfit,
    required this.netProfit,
    required this.createdAt,
    this.syncStatus = 'pending',
    this.items = const [],
  });

  final String clientUuid;
  final String receiptCode;
  final String customerName;
  final PaymentMethod paymentMethod;
  final int subtotal;
  final int discount;
  final int tax;
  final int total;
  final int totalCogs;
  final int grossProfit;
  final int netProfit;
  final DateTime createdAt;
  final String syncStatus;
  final List<TransactionItemModel> items;

  Map<String, Object?> toMap() => {
        'client_uuid': clientUuid,
        'receipt_code': receiptCode,
        'customer_name': customerName,
        'payment_method': paymentMethod.code,
        'subtotal': subtotal,
        'discount': discount,
        'tax': tax,
        'total': total,
        'total_cogs': totalCogs,
        'gross_profit': grossProfit,
        'net_profit': netProfit,
        'created_at': createdAt.toLocal().toIso8601String(),
        'sync_status': syncStatus,
      };

  factory TransactionModel.fromMap(
    Map<String, Object?> map, {
    List<TransactionItemModel> items = const [],
  }) =>
      TransactionModel(
        clientUuid: map['client_uuid']! as String,
        receiptCode: map['receipt_code']! as String,
        customerName: map['customer_name']! as String,
        paymentMethod: PaymentMethod.fromCode(map['payment_method']! as String),
        subtotal: (map['subtotal']! as num).toInt(),
        discount: (map['discount']! as num).toInt(),
        tax: (map['tax']! as num).toInt(),
        total: (map['total']! as num).toInt(),
        totalCogs: (map['total_cogs']! as num).toInt(),
        grossProfit: (map['gross_profit']! as num).toInt(),
        netProfit: (map['net_profit']! as num).toInt(),
        createdAt: DateTime.parse(map['created_at']! as String).toLocal(),
        syncStatus: (map['sync_status'] as String?) ?? 'pending',
        items: items,
      );

  Map<String, Object?> toSyncPayload() => {
        ...toMap(),
        'items': items.map((item) => item.toMap()).toList(),
      };
}
