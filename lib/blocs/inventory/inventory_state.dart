import 'package:equatable/equatable.dart';
import '../../data/models/product.dart';

abstract class InventoryState extends Equatable {
  const InventoryState();

  @override
  List<Object?> get props => [];
}

class InventoryInitial extends InventoryState {}

class InventoryLoading extends InventoryState {}

class InventoryLoaded extends InventoryState {
  final List<Product> products;
  final String searchQuery;

  const InventoryLoaded({
    required this.products,
    this.searchQuery = '',
  });

  // Helper getters for UI dashboards
  int get totalProducts => products.length;
  int get inStockCount => products.where((p) => p.stockQty > 0).length;
  int get outOfStockCount => products.where((p) => p.stockQty <= 0).length;

  InventoryLoaded copyWith({
    List<Product>? products,
    String? searchQuery,
  }) {
    return InventoryLoaded(
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [products, searchQuery];
}

class InventoryFailure extends InventoryState {
  final String error;
  const InventoryFailure(this.error);

  @override
  List<Object?> get props => [error];
}
