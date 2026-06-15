import 'package:sqflite/sqflite.dart';
import '../../models/bill_item.dart';
import '../database_helper.dart';

class BillItemDao {
  final DatabaseHelper _dbHelper;

  BillItemDao(this._dbHelper);

  Future<Database> get _db async => await _dbHelper.database;

  Future<int> insertBillItem(BillItem item) async {
    final db = await _db;
    return await db.insert(
      'bill_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BillItem>> getBillItemsForBill(String billId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'bill_items',
      where: 'bill_id = ?',
      whereArgs: [billId],
    );
    return maps.map((map) => BillItem.fromMap(map)).toList();
  }

  Future<int> deleteBillItemsForBill(String billId) async {
    final db = await _db;
    return await db.delete(
      'bill_items',
      where: 'bill_id = ?',
      whereArgs: [billId],
    );
  }
}
