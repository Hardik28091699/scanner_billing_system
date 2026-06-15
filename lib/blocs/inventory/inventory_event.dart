import 'package:equatable/equatable.dart';
import '../../data/models/product.dart';

abstract class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadInventory extends InventoryEvent {}

class AddInventoryItem extends InventoryEvent {
  final Product product;
  const AddInventoryItem(this.product);

  @override
  List<Object?> get props => [product];
}

class UpdateInventoryStock extends InventoryEvent {
  final String productId;
  final int newQty;
  const UpdateInventoryStock(this.productId, this.newQty);

  @override
  List<Object?> get props => [productId, newQty];
}

class SearchInventory extends InventoryEvent {
  final String query;
  const SearchInventory(this.query);

  @override
  List<Object?> get props => [query];
}

class UpdateInventoryProduct extends InventoryEvent {
  final Product product;
  const UpdateInventoryProduct(this.product);

  @override
  List<Object?> get props => [product];
}
