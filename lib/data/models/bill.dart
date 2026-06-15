import 'package:equatable/equatable.dart';
import 'bill_item.dart';

enum BillStatus { draft, completed, cancelled }
enum SyncStatus { pending, synced, failed }

class Bill extends Equatable {
  final String id;
  final String billNumber;   // Auto-generated: "INV-20240612-001"
  final List<BillItem> items;
  final double subtotal;
  final double discountPercent;
  final double discountAmount;
  final double taxableAmount;
  final double totalGst;
  final double grandTotal;
  final String? customerName;
  final String? customerPhone;
  final DateTime createdAt;
  final BillStatus status;
  final SyncStatus syncStatus;
  final String? paymentMode;  // "cash", "upi", "card"
  final String storeId;       // Store identification for multi-tenant billing

  const Bill({
    required this.id,
    required this.billNumber,
    this.items = const [],
    required this.subtotal,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    required this.taxableAmount,
    required this.totalGst,
    required this.grandTotal,
    this.customerName,
    this.customerPhone,
    required this.createdAt,
    this.status = BillStatus.completed,
    this.syncStatus = SyncStatus.pending,
    this.paymentMode = 'cash',
    this.storeId = 'default_store',
  });

  Bill copyWith({
    String? id,
    String? billNumber,
    List<BillItem>? items,
    double? subtotal,
    double? discountPercent,
    double? discountAmount,
    double? taxableAmount,
    double? totalGst,
    double? grandTotal,
    String? customerName,
    String? customerPhone,
    DateTime? createdAt,
    BillStatus? status,
    SyncStatus? syncStatus,
    String? paymentMode,
    String? storeId,
  }) {
    return Bill(
      id: id ?? this.id,
      billNumber: billNumber ?? this.billNumber,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      discountPercent: discountPercent ?? this.discountPercent,
      discountAmount: discountAmount ?? this.discountAmount,
      taxableAmount: taxableAmount ?? this.taxableAmount,
      totalGst: totalGst ?? this.totalGst,
      grandTotal: grandTotal ?? this.grandTotal,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      paymentMode: paymentMode ?? this.paymentMode,
      storeId: storeId ?? this.storeId,
    );
  }

  // Convert Bill into Map for SQLite (items are stored separately in the bill_items table)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bill_number': billNumber,
      'subtotal': subtotal,
      'discount_percent': discountPercent,
      'discount_amount': discountAmount,
      'taxable_amount': taxableAmount,
      'total_gst': totalGst,
      'grand_total': grandTotal,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'created_at': createdAt.toIso8601String(),
      'status': status.name,
      'sync_status': syncStatus.name,
      'payment_mode': paymentMode,
      'store_id': storeId,
    };
  }

  // Extract Bill from Map (SQLite) - items should be fetched and set separately via copyWith
  factory Bill.fromMap(Map<String, dynamic> map, {List<BillItem> items = const []}) {
    return Bill(
      id: map['id'] as String,
      billNumber: map['bill_number'] as String,
      items: items,
      subtotal: (map['subtotal'] as num).toDouble(),
      discountPercent: (map['discount_percent'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
      taxableAmount: (map['taxable_amount'] as num).toDouble(),
      totalGst: (map['total_gst'] as num).toDouble(),
      grandTotal: (map['grand_total'] as num).toDouble(),
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      status: BillStatus.values.byName(map['status'] as String? ?? 'completed'),
      syncStatus: SyncStatus.values.byName(map['sync_status'] as String? ?? 'pending'),
      paymentMode: map['payment_mode'] as String? ?? 'cash',
      storeId: map['store_id'] as String? ?? 'default_store',
    );
  }

  // Convert Bill to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'billNumber': billNumber,
      'subtotal': subtotal,
      'discountPercent': discountPercent,
      'discountAmount': discountAmount,
      'taxableAmount': taxableAmount,
      'totalGst': totalGst,
      'grandTotal': grandTotal,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
      'syncStatus': syncStatus.name,
      'paymentMode': paymentMode,
      'storeId': storeId,
    };
  }

  // Extract Bill from JSON (Firestore) - items subcollection can be populated manually
  factory Bill.fromJson(Map<String, dynamic> json, {List<BillItem> items = const []}) {
    return Bill(
      id: json['id'] as String,
      billNumber: json['billNumber'] as String,
      items: items,
      subtotal: (json['subtotal'] as num).toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      taxableAmount: (json['taxableAmount'] as num).toDouble(),
      totalGst: (json['totalGst'] as num).toDouble(),
      grandTotal: (json['grandTotal'] as num).toDouble(),
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: BillStatus.values.byName(json['status'] as String? ?? 'completed'),
      syncStatus: SyncStatus.values.byName(json['syncStatus'] as String? ?? 'synced'),
      paymentMode: json['paymentMode'] as String? ?? 'cash',
      storeId: json['storeId'] as String? ?? 'default_store',
    );
  }

  @override
  List<Object?> get props => [id, billNumber, syncStatus, items, grandTotal, storeId];
}
