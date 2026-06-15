import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/bill_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(const CartState()) {
    on<CartItemAdded>(_onItemAdded);
    on<CartItemRemoved>(_onItemRemoved);
    on<CartQuantityUpdated>(_onQuantityUpdated);
    on<CartDiscountChanged>(_onDiscountChanged);
    on<CartCleared>(_onCleared);
  }

  void _onItemAdded(CartItemAdded event, Emitter<CartState> emit) {
    final existing = state.items.indexWhere((i) => i.productId == event.product.id);
    if (existing >= 0) {
      // Increment quantity of existing item
      final updatedItems = [...state.items];
      final old = updatedItems[existing];
      final newQty = old.quantity + event.quantity;
      updatedItems[existing] = old.copyWith(
        quantity: newQty,
        itemTotal: old.price * newQty,
      );
      emit(state.copyWith(items: updatedItems));
    } else {
      final newItem = BillItem(
        id: const Uuid().v4(),
        billId: '',
        productId: event.product.id,
        productName: event.product.name,
        price: event.product.price,
        quantity: event.quantity,
        netWeight: event.product.netWeight,
        gstRate: event.product.gstRate,
        itemTotal: event.product.price * event.quantity,
      );
      emit(state.copyWith(items: [...state.items, newItem]));
    }
  }

  void _onItemRemoved(CartItemRemoved event, Emitter<CartState> emit) {
    emit(state.copyWith(
      items: state.items.where((i) => i.productId != event.productId).toList(),
    ));
  }

  void _onQuantityUpdated(CartQuantityUpdated event, Emitter<CartState> emit) {
    if (event.quantity <= 0) {
      emit(state.copyWith(
        items: state.items.where((i) => i.productId != event.productId).toList(),
      ));
      return;
    }
    final updatedItems = state.items.map((i) {
      if (i.productId == event.productId) {
        return i.copyWith(quantity: event.quantity, itemTotal: i.price * event.quantity);
      }
      return i;
    }).toList();
    emit(state.copyWith(items: updatedItems));
  }

  void _onDiscountChanged(CartDiscountChanged event, Emitter<CartState> emit) {
    final clamped = event.discountPercent.clamp(0.0, 100.0);
    emit(state.copyWith(discountPercent: clamped));
  }

  void _onCleared(CartCleared event, Emitter<CartState> emit) {
    emit(const CartState());
  }
}
