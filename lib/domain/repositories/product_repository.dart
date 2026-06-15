import '../../data/models/product.dart';
import '../../data/local/daos/product_dao.dart';
import '../../data/remote/product_lookup_service.dart';
import '../../data/remote/firestore_service.dart';

class ProductRepository {
  final ProductDao _productDao;
  final ProductLookupService _lookupService;
  final FirestoreService _firestoreService;

  ProductRepository(this._productDao, this._lookupService, this._firestoreService);

  Future<List<Product>> getProducts() async {
    final storeId = _firestoreService.getActiveStoreId();
    return await _productDao.getProducts(storeId);
  }

  Future<Product?> getProductById(String id) async {
    final storeId = _firestoreService.getActiveStoreId();
    return await _productDao.getProductById(id, storeId);
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    return await _lookupService.lookupBarcode(barcode);
  }

  Future<void> saveProduct(Product product) async {
    final storeId = _firestoreService.getActiveStoreId();
    final stampedProduct = product.copyWith(storeId: storeId);

    // 1. Save locally
    await _productDao.insertProduct(stampedProduct);

    // 2. Sync to firestore if online
    if (_firestoreService.isFirebaseEnabled) {
      try {
        await _firestoreService.saveProduct(stampedProduct);
        // Mark as synced locally
        await _productDao.insertProduct(stampedProduct.copyWith(isSynced: true));
      } catch (e) {
        print('Firestore product save failed (will sync later): $e');
      }
    }
  }

  Future<void> updateStock(String productId, int newQty) async {
    final storeId = _firestoreService.getActiveStoreId();
    await _productDao.updateStock(productId, newQty, storeId);

    // Sync to Firestore if active
    final product = await _productDao.getProductById(productId, storeId);
    if (product != null && _firestoreService.isFirebaseEnabled) {
      try {
        await _firestoreService.saveProduct(product);
        await _productDao.insertProduct(product.copyWith(isSynced: true));
      } catch (e) {
        print('Firestore stock update sync failed: $e');
      }
    }
  }
}
