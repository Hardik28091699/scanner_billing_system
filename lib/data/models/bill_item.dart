import 'package:equatable/equatable.dart';

class BillItem extends Equatable {
  final String id;
  final String billId;
  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final double? netWeight;
  final double gstRate;
  final double itemTotal;    // price * quantity

  const BillItem({
    required this.id,
    required this.billId,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    this.netWeight,
    required this.gstRate,
    required this.itemTotal,
  });

  // Computed properties
  double get gstAmount => itemTotal * gstRate / 100;
  double get totalWithGst => itemTotal + gstAmount;

  BillItem copyWith({
    String? id,
    String? billId,
    String? productId,
    String? productName,
    double? price,
    int? quantity,
    double? netWeight,
    double? gstRate,
    double? itemTotal,
  }) {
    return BillItem(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      netWeight: netWeight ?? this.netWeight,
      gstRate: gstRate ?? this.gstRate,
      itemTotal: itemTotal ?? (price != null || quantity != null ? (price ?? this.price) * (quantity ?? this.quantity) : this.itemTotal),
    );
  }

  // Convert BillItem into Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_id': billId,
      'product_id': productId,
      'product_name': productName,
      'price': price,
      'quantity': quantity,
      'net_weight': netWeight,
      'gst_rate': gstRate,
      'item_total': itemTotal,
    };
  }

  // Extract BillItem from Map (SQLite)
  factory BillItem.fromMap(Map<String, dynamic> map) {
    return BillItem(
      id: map['id'] as String,
      billId: map['bill_id'] as String,
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'] as int,
      netWeight: map['net_weight'] != null ? (map['net_weight'] as num).toDouble() : null,
      gstRate: (map['gst_rate'] as num).toDouble(),
      itemTotal: (map['item_total'] as num).toDouble(),
    );
  }

  // Convert BillItem into JSON Map for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
      'netWeight': netWeight,
      'gstRate': gstRate,
      'itemTotal': itemTotal,
    };
  }

  // Extract BillItem from JSON Map (Firestore)
  factory BillItem.fromJson(Map<String, dynamic> json, String billId) {
    return BillItem(
      id: json['id'] as String,
      billId: billId,
      productId: json['productId'] as String,
      productName: json['productName'] as String,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int,
      netWeight: json['netWeight'] != null ? (json['netWeight'] as num).toDouble() : null,
      gstRate: (json['gstRate'] as num).toDouble(),
      itemTotal: (json['itemTotal'] as num).toDouble(),
    );
  }

  @override
  List<Object?> get props => [id, billId, productId, productName, price, quantity, netWeight, gstRate, itemTotal];
}
