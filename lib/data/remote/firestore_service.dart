import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/bill.dart';
import '../models/product.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  String? _customStoreId;

  void setCustomStoreId(String? storeId) {
    _customStoreId = storeId;
  }

  // Helper to check if Firebase is configured/initialized
  bool get isFirebaseEnabled {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore? get _firestore {
    if (!isFirebaseEnabled) return null;
    return FirebaseFirestore.instance;
  }

  FirebaseAuth? get _auth {
    if (!isFirebaseEnabled) return null;
    return FirebaseAuth.instance;
  }

  String getActiveStoreId() {
    final user = _auth?.currentUser;
    if (user != null) {
      return user.uid;
    }
    return _customStoreId ?? 'default_store';
  }

  String _getBillsCollectionPath() {
    return 'stores/${getActiveStoreId()}/bills';
  }

  String _getProductsCollectionPath() {
    return 'stores/${getActiveStoreId()}/products';
  }

  Future<void> saveBill(Bill bill) async {
    final db = _firestore;
    if (db == null) throw Exception("Firebase is not initialized");

    try {
      final billsPath = _getBillsCollectionPath();
      final billDocRef = db.collection(billsPath).doc(bill.id);

      // Run transaction or batch to save bill + its items subcollection
      final batch = db.batch();
      
      // Save main bill document with active storeId
      batch.set(billDocRef, bill.copyWith(storeId: getActiveStoreId()).toJson());

      // Save items in subcollection
      for (final item in bill.items) {
        final itemDocRef = billDocRef.collection('items').doc(item.id);
        batch.set(itemDocRef, item.toJson());
      }

      await batch.commit();
    } catch (e) {
      print('Firestore saveBill failed: $e');
      rethrow;
    }
  }

  Stream<List<Bill>> getBillsStream() {
    final db = _firestore;
    if (db == null) {
      // Return empty stream if offline
      return Stream.value([]);
    }

    try {
      final billsPath = _getBillsCollectionPath();
      return db
          .collection(billsPath)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) {
              return Bill.fromJson(doc.data());
            }).toList();
          })
          .handleError((error) {
            print('Firestore getBillsStream error (likely permissions/API disabled): $error');
            return <Bill>[];
          });
    } catch (e) {
      print('Firestore getBillsStream initialization failed: $e');
      return Stream.value([]);
    }
  }

  Future<void> syncPendingBills(List<Bill> bills) async {
    final db = _firestore;
    if (db == null) throw Exception("Firebase is not initialized");

    try {
      final billsPath = _getBillsCollectionPath();
      final batch = db.batch();
      final activeStore = getActiveStoreId();

      for (final bill in bills) {
        final billDocRef = db.collection(billsPath).doc(bill.id);
        batch.set(billDocRef, bill.copyWith(syncStatus: SyncStatus.synced, storeId: activeStore).toJson());

        for (final item in bill.items) {
          final itemDocRef = billDocRef.collection('items').doc(item.id);
          batch.set(itemDocRef, item.toJson());
        }
      }

      await batch.commit();
    } catch (e) {
      print('Firestore syncPendingBills failed: $e');
      rethrow;
    }
  }

  Future<void> saveProduct(Product p) async {
    final db = _firestore;
    if (db == null) throw Exception("Firebase is not initialized");

    try {
      final productsPath = _getProductsCollectionPath();
      await db.collection(productsPath).doc(p.id).set(p.copyWith(storeId: getActiveStoreId()).toJson());
    } catch (e) {
      print('Firestore saveProduct failed: $e');
      rethrow;
    }
  }

  Future<List<Product>> getProducts() async {
    final db = _firestore;
    if (db == null) return [];

    try {
      final productsPath = _getProductsCollectionPath();
      final snapshot = await db.collection(productsPath).get();
      return snapshot.docs.map((doc) => Product.fromJson(doc.data())).toList();
    } catch (e) {
      print('Firestore getProducts failed (likely Firestore API not enabled or offline): $e');
      return [];
    }
  }

  Future<void> updateSyncStatus(String billId, SyncStatus status) async {
    final db = _firestore;
    if (db == null) return;

    try {
      final billsPath = _getBillsCollectionPath();
      await db.collection(billsPath).doc(billId).update({
        'syncStatus': status.name,
      });
    } catch (e) {
      print('Firestore updateSyncStatus failed: $e');
    }
  }
}
