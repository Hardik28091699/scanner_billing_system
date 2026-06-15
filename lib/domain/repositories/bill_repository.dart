import '../../data/models/bill.dart';
import '../../data/models/bill_item.dart';
import '../../data/local/daos/bill_dao.dart';
import '../../data/local/daos/bill_item_dao.dart';
import '../../data/remote/firestore_service.dart';

class BillRepository {
  final BillDao _billDao;
  final BillItemDao _billItemDao;
  final FirestoreService _firestoreService;

  BillRepository(this._billDao, this._billItemDao, this._firestoreService);

  // Generate unique sequential invoice number
  Future<String> generateBillNumber() async {
    final now = DateTime.now();
    final year = now.year.toString();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    final dateStr = '$year$month$day';
    
    final storeId = _firestoreService.getActiveStoreId();
    final count = await _billDao.getBillsCount(storeId);
    final sequence = (count + 1).toString().padLeft(3, '0');
    
    return 'INV-$dateStr-$sequence';
  }

  // Save bill locally (header + item sub-rows)
  Future<void> saveBillLocally(Bill bill) async {
    final storeId = _firestoreService.getActiveStoreId();
    final stampedBill = bill.copyWith(storeId: storeId);
    
    await _billDao.insertBill(stampedBill);
    for (final item in stampedBill.items) {
      // Ensure bill_id link is set correctly
      final linkedItem = item.billId.isEmpty ? item.copyWith(billId: stampedBill.id) : item;
      await _billItemDao.insertBillItem(linkedItem);
    }
  }

  // Attempt to sync a single bill to Firestore
  Future<void> trySyncBill(Bill bill) async {
    if (!_firestoreService.isFirebaseEnabled) return;

    final storeId = _firestoreService.getActiveStoreId();
    final stampedBill = bill.copyWith(storeId: storeId);

    try {
      // Fetch full bill with items if they are missing
      List<BillItem> items = stampedBill.items;
      if (items.isEmpty) {
        items = await _billItemDao.getBillItemsForBill(stampedBill.id);
      }
      final fullBill = stampedBill.copyWith(items: items);

      await _firestoreService.saveBill(fullBill);
      await _billDao.updateBillSyncStatus(stampedBill.id, SyncStatus.synced.name, storeId);
    } catch (e) {
      print('Firestore sync failed: $e. Leaving status as pending.');
      await _billDao.updateBillSyncStatus(stampedBill.id, SyncStatus.failed.name, storeId);
    }
  }

  // Retrieve all bills with items populated
  Future<List<Bill>> getBillsHistory() async {
    final storeId = _firestoreService.getActiveStoreId();
    final bills = await _billDao.getBills(storeId);
    final assembled = <Bill>[];
    for (final bill in bills) {
      final items = await _billItemDao.getBillItemsForBill(bill.id);
      assembled.add(bill.copyWith(items: items));
    }
    return assembled;
  }

  // Retrieve pending sync bills
  Future<List<Bill>> getPendingBills() async {
    final storeId = _firestoreService.getActiveStoreId();
    final bills = await _billDao.getPendingBills(storeId);
    final assembled = <Bill>[];
    for (final bill in bills) {
      final items = await _billItemDao.getBillItemsForBill(bill.id);
      assembled.add(bill.copyWith(items: items));
    }
    return assembled;
  }

  // Update sync status manually
  Future<void> updateSyncStatus(String id, SyncStatus status) async {
    final storeId = _firestoreService.getActiveStoreId();
    await _billDao.updateBillSyncStatus(id, status.name, storeId);
    if (_firestoreService.isFirebaseEnabled) {
      try {
        await _firestoreService.updateSyncStatus(id, status);
      } catch (e) {
        print('Remote update sync status error: $e');
      }
    }
  }
}
