import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';
import '../database_helper.dart';

class ProductDao {
  final DatabaseHelper _dbHelper;

  ProductDao(this._dbHelper);

  Future<Database> get _db async => await _dbHelper.database;

  Future<int> insertProduct(Product product) async {
    final db = await _db;
    return await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Product?> getProductByBarcode(String barcode, String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'barcode = ? AND store_id = ?',
      whereArgs: [barcode, storeId],
    );

    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<Product?> getProductById(String id, String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'id = ? AND store_id = ?',
      whereArgs: [id, storeId],
    );

    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<List<Product>> getProducts(String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'store_id = ?',
      whereArgs: [storeId],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<int> updateProduct(Product product) async {
    final db = await _db;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ? AND store_id = ?',
      whereArgs: [product.id, product.storeId],
    );
  }

  Future<int> updateStock(String productId, int newQty, String storeId) async {
    final db = await _db;
    return await db.update(
      'products',
      {'stock_qty': newQty, 'updated_at': DateTime.now().toIso8601String(), 'is_synced': 0},
      where: 'id = ? AND store_id = ?',
      whereArgs: [productId, storeId],
    );
  }

  Future<int> deleteProduct(String id, String storeId) async {
    final db = await _db;
    return await db.delete(
      'products',
      where: 'id = ? AND store_id = ?',
      whereArgs: [id, storeId],
    );
  }

  // Clear products of a specific store (useful during sync reloads)
  Future<int> clearStoreProducts(String storeId) async {
    final db = await _db;
    return await db.delete(
      'products',
      where: 'store_id = ?',
      whereArgs: [storeId],
    );
  }
}
