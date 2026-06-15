import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../data/models/product.dart';
import '../local/daos/product_dao.dart';
import 'firestore_service.dart';

class ProductLookupService {
  final ProductDao _productDao;
  final FirestoreService _firestoreService;

  ProductLookupService(this._productDao, this._firestoreService);

  Future<Product?> lookupBarcode(String barcode) async {
    final storeId = _firestoreService.getActiveStoreId();

    // 1. Check local sqflite products table (offline-first)
    try {
      final localProduct = await _productDao.getProductByBarcode(barcode, storeId);
      if (localProduct != null) {
        return localProduct;
      }
    } catch (e) {
      // Log local lookup error, fall through to remote
      print('Local product lookup error: $e');
    }

    // 2. Check Firestore products collection (user's own catalog)
    if (_firestoreService.isFirebaseEnabled) {
      try {
        final remoteProducts = await _firestoreService.getProducts();
        final match = remoteProducts.where((p) => p.barcode == barcode);
        if (match.isNotEmpty) {
          // Cache locally for future offline use
          final matchedProduct = match.first.copyWith(storeId: storeId);
          await _productDao.insertProduct(matchedProduct);
          return matchedProduct;
        }
      } catch (e) {
        print('Firestore product lookup error: $e');
      }
    }

    // 3. Check Open Food Facts API
    try {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json');
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          final p = data['product'];
          final productName = p['product_name'] as String? ?? 'Unknown Product';
          final brand = p['brands'] as String?;
          final category = (p['categories'] as String?)?.split(',').first.trim();
          
          // Try to extract net weight and unit (e.g. from "70 g" or "200 ml")
          double? netWeight;
          String? unit;
          final quantityStr = p['quantity'] as String?;
          if (quantityStr != null) {
            final match = RegExp(r'(\d+(?:\.\d+)?)\s*([a-zA-Z]+)').firstMatch(quantityStr);
            if (match != null) {
              netWeight = double.tryParse(match.group(1) ?? '');
              unit = match.group(2);
            }
          }

          final now = DateTime.now();
          final newProduct = Product(
            id: const Uuid().v4(),
            barcode: barcode,
            name: productName,
            price: 0.0, // Needs pricing set by user in manual form/cart edit
            netWeight: netWeight,
            unit: unit ?? 'pcs',
            brand: brand,
            category: category,
            gstRate: 18.0, // Default fallback GST
            stockQty: 0,
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            storeId: storeId,
          );

          // Save to local DB so it is ready next time
          await _productDao.insertProduct(newProduct);
          return newProduct;
        }
      }
    } catch (e) {
      print('Open Food Facts lookup error: $e');
    }

    // 4. Return null -> manual entry bottom sheet triggers
    return null;
  }
}
