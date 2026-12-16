enum PaymentMethod {
  cash('CASH', 'CASH (Tunai)'),
  ewallet('EWALLET', 'EWALLET (QRIS)');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;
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
        'created_at': createdAt.toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, Object?> toSyncPayload() => {
        ...toMap(),
        'items': items.map((item) => item.toMap()).toList(),
      };
}
