import 'package:sqflite/sqflite.dart';
import '../../models/bill.dart';
import '../database_helper.dart';

class BillDao {
  final DatabaseHelper _dbHelper;

  BillDao(this._dbHelper);

  Future<Database> get _db async => await _dbHelper.database;

  Future<int> insertBill(Bill bill) async {
    final db = await _db;
    return await db.insert(
      'bills',
      bill.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Bill?> getBillById(String id, String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'bills',
      where: 'id = ? AND store_id = ?',
      whereArgs: [id, storeId],
    );

    if (maps.isEmpty) return null;
    return Bill.fromMap(maps.first);
  }

  Future<List<Bill>> getBills(String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'bills',
      where: 'store_id = ?',
      whereArgs: [storeId],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Bill.fromMap(map)).toList();
  }

  Future<List<Bill>> getPendingBills(String storeId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'bills',
      where: 'sync_status = ? AND store_id = ?',
      whereArgs: ['pending', storeId],
      orderBy: 'created_at ASC',
    );
    return maps.map((map) => Bill.fromMap(map)).toList();
  }

  Future<int> updateBillSyncStatus(String id, String syncStatus, String storeId) async {
    final db = await _db;
    return await db.update(
      'bills',
      {'sync_status': syncStatus},
      where: 'id = ? AND store_id = ?',
      whereArgs: [id, storeId],
    );
  }

  Future<int> getBillsCount(String storeId) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM bills WHERE store_id = ?',
      [storeId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
