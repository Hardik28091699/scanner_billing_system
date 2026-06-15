import 'package:equatable/equatable.dart';
import '../../data/models/bill_item.dart';

class CartState extends Equatable {
  final List<BillItem> items;
  final double discountPercent;

  const CartState({
    this.items = const [],
    this.discountPercent = 0.0,
  });

  // All computed getters — pure, no side effects:
  double get subtotal => items.fold(0.0, (sum, i) => sum + i.itemTotal);
  double get discountAmount => subtotal * discountPercent / 100;
  double get taxableAmount => subtotal - discountAmount;
  
  // Computes the GST after applying the header discount on each item proportionately
  double get totalGst => items.fold(0.0, (sum, i) =>
      sum + (i.itemTotal - (i.itemTotal * discountPercent / 100)) * i.gstRate / 100);
      
  double get grandTotal => taxableAmount + totalGst;

  Map<double, double> get gstBreakdown {
    final map = <double, double>{};
    for (final item in items) {
      final taxable = item.itemTotal * (1 - discountPercent / 100);
      map[item.gstRate] = (map[item.gstRate] ?? 0.0) + taxable * item.gstRate / 100;
    }
    return map;
  }
  
  bool get isEmpty => items.isEmpty;
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  CartState copyWith({
    List<BillItem>? items,
    double? discountPercent,
  }) {
    return CartState(
      items: items ?? this.items,
      discountPercent: discountPercent ?? this.discountPercent,
    );
  }

  @override
  List<Object?> get props => [items, discountPercent];
}
