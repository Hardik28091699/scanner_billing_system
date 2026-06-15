import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('scanbill.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Safely add store_id column to existing version 1 tables
      try {
        await db.execute('ALTER TABLE products ADD COLUMN store_id TEXT DEFAULT "default_store"');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE bills ADD COLUMN store_id TEXT DEFAULT "default_store"');
      } catch (_) {}
    }
  }

  Future<void> _createDB(Database db, int version) async {
    // Enable foreign key support
    await db.execute('PRAGMA foreign_keys = ON');

    // Create products table
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        barcode TEXT NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        net_weight REAL,
        unit TEXT,
        brand TEXT,
        category TEXT,
        gst_rate REAL DEFAULT 18.0,
        stock_qty INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_synced INTEGER DEFAULT 0,
        store_id TEXT DEFAULT 'default_store',
        UNIQUE(barcode, store_id)
      )
    ''');

    // Create bills table
    await db.execute('''
      CREATE TABLE bills (
        id TEXT PRIMARY KEY,
        bill_number TEXT UNIQUE NOT NULL,
        subtotal REAL NOT NULL,
        discount_percent REAL DEFAULT 0,
        discount_amount REAL DEFAULT 0,
        taxable_amount REAL NOT NULL,
        total_gst REAL NOT NULL,
        grand_total REAL NOT NULL,
        customer_name TEXT,
        customer_phone TEXT,
        created_at TEXT NOT NULL,
        status TEXT DEFAULT 'completed',
        sync_status TEXT DEFAULT 'pending',
        payment_mode TEXT DEFAULT 'cash',
        store_id TEXT DEFAULT 'default_store'
      )
    ''');

    // Create bill_items table
    await db.execute('''
      CREATE TABLE bill_items (
        id TEXT PRIMARY KEY,
        bill_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        net_weight REAL,
        gst_rate REAL NOT NULL,
        item_total REAL NOT NULL,
        FOREIGN KEY (bill_id) REFERENCES bills(id) ON DELETE CASCADE
      )
    ''');

    // Prepopulate database with mock products for easy testing
    await _prepopulateProducts(db);
  }

  Future<void> _prepopulateProducts(Database db) async {
    final now = DateTime.now().toIso8601String();
    final mockProducts = [
      {
        'id': const Uuid().v4(),
        'barcode': '8901058863618',
        'name': 'Maggi Noodles 70g',
        'price': 14.0,
        'net_weight': 70.0,
        'unit': 'g',
        'brand': 'Nestle',
        'category': 'Food',
        'gst_rate': 18.0,
        'stock_qty': 100,
        'created_at': now,
        'updated_at': now,
        'is_synced': 1,
      },
      {
        'id': const Uuid().v4(),
        'barcode': '8901396388439',
        'name': 'Dettol Liquid Soap 200ml',
        'price': 85.0,
        'net_weight': 200.0,
        'unit': 'ml',
        'brand': 'Reckitt',
        'category': 'Hygiene',
        'gst_rate': 12.0,
        'stock_qty': 50,
        'created_at': now,
        'updated_at': now,
        'is_synced': 1,
      },
      {
        'id': const Uuid().v4(),
        'barcode': '7622201732641',
        'name': 'Dairy Milk Silk 150g',
        'price': 160.0,
        'net_weight': 150.0,
        'unit': 'g',
        'brand': 'Cadbury',
        'category': 'Confectionery',
        'gst_rate': 18.0,
        'stock_qty': 75,
        'created_at': now,
        'updated_at': now,
        'is_synced': 1,
      },
      {
        'id': const Uuid().v4(),
        'barcode': '8901138834071',
        'name': 'Colgate MaxFresh 150g',
        'price': 95.0,
        'net_weight': 150.0,
        'unit': 'g',
        'brand': 'Colgate',
        'category': 'Personal Care',
        'gst_rate': 18.0,
        'stock_qty': 60,
        'created_at': now,
        'updated_at': now,
        'is_synced': 1,
      },
      {
        'id': const Uuid().v4(),
        'barcode': '1234567890',
        'name': 'Test Zero GST Product',
        'price': 100.0,
        'net_weight': 1.0,
        'unit': 'pcs',
        'brand': 'Generic',
        'category': 'Testing',
        'gst_rate': 0.0,
        'stock_qty': 999,
        'created_at': now,
        'updated_at': now,
        'is_synced': 1,
      }
    ];

    for (final product in mockProducts) {
      await db.insert('products', product, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
