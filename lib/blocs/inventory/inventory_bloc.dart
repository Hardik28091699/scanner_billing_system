import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/product_repository.dart';
import 'inventory_event.dart';
import 'inventory_state.dart';

class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  final ProductRepository _productRepository;

  InventoryBloc(this._productRepository) : super(InventoryInitial()) {
    on<LoadInventory>(_onLoadInventory);
    on<AddInventoryItem>(_onAddInventoryItem);
    on<UpdateInventoryStock>(_onUpdateInventoryStock);
    on<SearchInventory>(_onSearchInventory);
    on<UpdateInventoryProduct>(_onUpdateInventoryProduct);
  }

  Future<void> _onLoadInventory(LoadInventory event, Emitter<InventoryState> emit) async {
    emit(InventoryLoading());
    try {
      final products = await _productRepository.getProducts();
      emit(InventoryLoaded(products: products));
    } catch (e) {
      emit(InventoryFailure('Failed to load inventory: $e'));
    }
  }

  Future<void> _onAddInventoryItem(AddInventoryItem event, Emitter<InventoryState> emit) async {
    try {
      await _productRepository.saveProduct(event.product);
      final updatedProducts = await _productRepository.getProducts();
      if (state is InventoryLoaded) {
        emit(InventoryLoaded(
          products: updatedProducts,
          searchQuery: (state as InventoryLoaded).searchQuery,
        ));
      } else {
        emit(InventoryLoaded(products: updatedProducts));
      }
    } catch (e) {
      emit(InventoryFailure('Failed to add product to inventory: $e'));
    }
  }

  Future<void> _onUpdateInventoryStock(UpdateInventoryStock event, Emitter<InventoryState> emit) async {
    try {
      await _productRepository.updateStock(event.productId, event.newQty);
      final updatedProducts = await _productRepository.getProducts();
      if (state is InventoryLoaded) {
        emit(InventoryLoaded(
          products: updatedProducts,
          searchQuery: (state as InventoryLoaded).searchQuery,
        ));
      } else {
        emit(InventoryLoaded(products: updatedProducts));
      }
    } catch (e) {
      emit(InventoryFailure('Failed to update stock: $e'));
    }
  }

  Future<void> _onUpdateInventoryProduct(UpdateInventoryProduct event, Emitter<InventoryState> emit) async {
    try {
      await _productRepository.saveProduct(event.product);
      final updatedProducts = await _productRepository.getProducts();
      if (state is InventoryLoaded) {
        emit(InventoryLoaded(
          products: updatedProducts,
          searchQuery: (state as InventoryLoaded).searchQuery,
        ));
      } else {
        emit(InventoryLoaded(products: updatedProducts));
      }
    } catch (e) {
      emit(InventoryFailure('Failed to update product details: $e'));
    }
  }

  void _onSearchInventory(SearchInventory event, Emitter<InventoryState> emit) {
    if (state is InventoryLoaded) {
      final currentLoaded = state as InventoryLoaded;
      emit(currentLoaded.copyWith(searchQuery: event.query));
    }
  }
}
