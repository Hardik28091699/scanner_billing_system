import 'package:equatable/equatable.dart';
import '../../data/models/bill.dart';
import '../cart/cart_state.dart';

abstract class BillEvent extends Equatable {
  const BillEvent();
  @override
  List<Object?> get props => [];
}

class BillGenerateRequested extends BillEvent {
  final CartState cart;
  final String? customerName;
  final String? customerPhone;
  final String paymentMode;   // "cash" | "upi" | "card"

  const BillGenerateRequested({
    required this.cart,
    this.customerName,
    this.customerPhone,
    this.paymentMode = 'cash',
  });

  @override
  List<Object?> get props => [cart, customerName, customerPhone, paymentMode];
}

class BillPdfRequested extends BillEvent {
  final Bill bill;
  const BillPdfRequested(this.bill);
  @override
  List<Object?> get props => [bill.id];
}
