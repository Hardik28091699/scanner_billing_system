import 'package:equatable/equatable.dart';

class Product extends Equatable {
  final String id;
  final String barcode;
  final String name;
  final double price;        // MRP
  final double? netWeight;   // in grams or ml
  final String? unit;        // "g", "ml", "pcs"
  final String? brand;
  final String? category;
  final double gstRate;      // e.g. 5.0, 12.0, 18.0, 28.0
  final int stockQty;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;
  final String storeId;      // store identification for multi-tenant inventory

  const Product({
    required this.id,
    required this.barcode,
    required this.name,
    required this.price,
    this.netWeight,
    this.unit,
    this.brand,
    this.category,
    this.gstRate = 18.0,
    this.stockQty = 0,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
    this.storeId = 'default_store',
  });

  Product copyWith({
    String? id,
    String? barcode,
    String? name,
    double? price,
    double? netWeight,
    String? unit,
    String? brand,
    String? category,
    double? gstRate,
    int? stockQty,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    String? storeId,
  }) {
    return Product(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      price: price ?? this.price,
      netWeight: netWeight ?? this.netWeight,
      unit: unit ?? this.unit,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      gstRate: gstRate ?? this.gstRate,
      stockQty: stockQty ?? this.stockQty,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      storeId: storeId ?? this.storeId,
    );
  }

  // Convert a Product into a Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barcode': barcode,
      'name': name,
      'price': price,
      'net_weight': netWeight,
      'unit': unit,
      'brand': brand,
      'category': category,
      'gst_rate': gstRate,
      'stock_qty': stockQty,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_synced': isSynced ? 1 : 0,
      'store_id': storeId,
    };
  }

  // Extract a Product from a Map (SQLite)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      barcode: map['barcode'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      netWeight: map['net_weight'] != null ? (map['net_weight'] as num).toDouble() : null,
      unit: map['unit'] as String?,
      brand: map['brand'] as String?,
      category: map['category'] as String?,
      gstRate: (map['gst_rate'] as num?)?.toDouble() ?? 18.0,
      stockQty: map['stock_qty'] as int? ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
      storeId: map['store_id'] as String? ?? 'default_store',
    );
  }

  // Convert a Product into a JSON Map for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'barcode': barcode,
      'name': name,
      'price': price,
      'netWeight': netWeight,
      'unit': unit,
      'brand': brand,
      'category': category,
      'gstRate': gstRate,
      'stockQty': stockQty,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'storeId': storeId,
    };
  }

  // Extract a Product from a JSON Map (Firestore)
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      barcode: json['barcode'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      netWeight: json['netWeight'] != null ? (json['netWeight'] as num).toDouble() : null,
      unit: json['unit'] as String?,
      brand: json['brand'] as String?,
      category: json['category'] as String?,
      gstRate: (json['gstRate'] as num?)?.toDouble() ?? 18.0,
      stockQty: json['stockQty'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isSynced: true, // Since it came from Firestore, it is synced
      storeId: json['storeId'] as String? ?? 'default_store',
    );
  }

  @override
  List<Object?> get props => [
        id,
        barcode,
        name,
        price,
        netWeight,
        unit,
        brand,
        category,
        gstRate,
        stockQty,
        createdAt,
        updatedAt,
        isSynced,
        storeId,
      ];
}
