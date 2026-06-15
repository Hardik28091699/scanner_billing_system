import 'package:equatable/equatable.dart';
import '../../data/models/product.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();
  @override
  List<Object?> get props => [];
}

class CartItemAdded extends CartEvent {
  final Product product;
  final int quantity;   // default 1
  const CartItemAdded(this.product, {this.quantity = 1});
  @override
  List<Object?> get props => [product.id, quantity];
}

class CartItemRemoved extends CartEvent {
  final String productId;
  const CartItemRemoved(this.productId);
  @override
  List<Object?> get props => [productId];
}

class CartQuantityUpdated extends CartEvent {
  final String productId;
  final int quantity;
  const CartQuantityUpdated(this.productId, this.quantity);
  @override
  List<Object?> get props => [productId, quantity];
}

class CartDiscountChanged extends CartEvent {
  final double discountPercent;   // 0–100
  const CartDiscountChanged(this.discountPercent);
  @override
  List<Object?> get props => [discountPercent];
}

class CartCleared extends CartEvent {}
