class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.sellPrice,
    required this.costPrice,
    required this.stock,
    this.isDeleted = false,
    required this.updatedAt,
  });

  static const List<String> categories = ['Makanan', 'Minuman', 'Snack'];

  final String id;
  final String name;
  final String category;
  final int sellPrice;
  final int costPrice;
  final int stock;
  final bool isDeleted;
  final DateTime updatedAt;

  int get unitProfit => sellPrice - costPrice;

  double get grossMarginPercent =>
      sellPrice <= 0 ? 0 : (unitProfit / sellPrice) * 100;

  ProductModel copyWith({
    String? id,
    String? name,
    String? category,
    int? sellPrice,
    int? costPrice,
    int? stock,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      sellPrice: sellPrice ?? this.sellPrice,
      costPrice: costPrice ?? this.costPrice,
      stock: stock ?? this.stock,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'sell_price': sellPrice,
        'cost_price': costPrice,
        'stock': stock,
        'is_deleted': isDeleted ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory ProductModel.fromMap(Map<String, Object?> map) => ProductModel(
        id: map['id']! as String,
        name: map['name']! as String,
        category: map['category']! as String,
        sellPrice: map['sell_price']! as int,
        costPrice: map['cost_price']! as int,
        stock: map['stock']! as int,
        isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
        updatedAt: DateTime.parse(map['updated_at']! as String),
      );
}
