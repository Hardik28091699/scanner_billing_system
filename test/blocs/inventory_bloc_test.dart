import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:scanner_billing/data/models/product.dart';
import 'package:scanner_billing/domain/repositories/product_repository.dart';
import 'package:scanner_billing/blocs/inventory/inventory_bloc.dart';
import 'package:scanner_billing/blocs/inventory/inventory_event.dart';
import 'package:scanner_billing/blocs/inventory/inventory_state.dart';

class FakeProductRepository implements ProductRepository {
  final List<Product> _products = [];

  @override
  Future<List<Product>> getProducts() async {
    return List.from(_products);
  }

  @override
  Future<Product?> getProductById(String id) async {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      return _products.firstWhere((p) => p.barcode == barcode);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProduct(Product product) async {
    _products.removeWhere((p) => p.id == product.id);
    _products.add(product);
  }

  @override
  Future<void> updateStock(String productId, int newQty) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx != -1) {
      _products[idx] = _products[idx].copyWith(stockQty: newQty);
    }
  }
  
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeProductRepository fakeProductRepository;
  late Product mockProduct;

  setUp(() {
    fakeProductRepository = FakeProductRepository();
    mockProduct = Product(
      id: 'prod-100',
      barcode: '999999999',
      name: 'Orange Juice 1L',
      price: 120.0,
      stockQty: 5,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      storeId: 'default_store',
    );
  });

  group('InventoryBloc Unit Tests', () {
    blocTest<InventoryBloc, InventoryState>(
      'emits InventoryLoaded with empty list initially when LoadInventory',
      build: () => InventoryBloc(fakeProductRepository),
      act: (bloc) => bloc.add(LoadInventory()),
      expect: () => [
        InventoryLoading(),
        const InventoryLoaded(products: []),
      ],
    );

    blocTest<InventoryBloc, InventoryState>(
      'adds product and emits loaded state with added item when AddInventoryItem',
      build: () => InventoryBloc(fakeProductRepository),
      act: (bloc) {
        bloc.add(LoadInventory());
        bloc.add(AddInventoryItem(mockProduct));
      },
      expect: () => [
        InventoryLoading(),
        const InventoryLoaded(products: []),
        InventoryLoaded(products: [mockProduct]),
      ],
    );

    blocTest<InventoryBloc, InventoryState>(
      'updates stock and emits loaded state with restocked product when UpdateInventoryStock',
      build: () => InventoryBloc(fakeProductRepository),
      seed: () => InventoryLoaded(products: [mockProduct]),
      act: (bloc) {
        fakeProductRepository.saveProduct(mockProduct);
        bloc.add(const UpdateInventoryStock('prod-100', 50));
      },
      expect: () => [
        InventoryLoaded(products: [mockProduct.copyWith(stockQty: 50)]),
      ],
    );

    blocTest<InventoryBloc, InventoryState>(
      'updates search query state when SearchInventory',
      build: () => InventoryBloc(fakeProductRepository),
      seed: () => const InventoryLoaded(products: []),
      act: (bloc) => bloc.add(const SearchInventory('juice')),
      expect: () => [
        const InventoryLoaded(products: [], searchQuery: 'juice'),
      ],
    );

    blocTest<InventoryBloc, InventoryState>(
      'updates product details and emits loaded state when UpdateInventoryProduct',
      build: () => InventoryBloc(fakeProductRepository),
      seed: () => InventoryLoaded(products: [mockProduct]),
      act: (bloc) {
        fakeProductRepository.saveProduct(mockProduct);
        bloc.add(UpdateInventoryProduct(mockProduct.copyWith(name: 'Apple Juice 1L', price: 150.0)));
      },
      expect: () => [
        InventoryLoaded(products: [mockProduct.copyWith(name: 'Apple Juice 1L', price: 150.0)]),
      ],
    );
  });
}
