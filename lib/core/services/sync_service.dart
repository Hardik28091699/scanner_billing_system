import '../../data/models/bill.dart';
import '../../data/local/daos/bill_dao.dart';
import '../../data/local/daos/bill_item_dao.dart';
import '../../data/local/database_helper.dart';
import '../../data/remote/firestore_service.dart';

class SyncResult {
  final int syncedCount;
  SyncResult(this.syncedCount);
}

class SyncService {
  final BillDao _billDao;
  final FirestoreService _firestoreService;
  late final BillItemDao _billItemDao;

  SyncService(this._billDao, this._firestoreService) {
    _billItemDao = BillItemDao(DatabaseHelper.instance);
  }

  // Fetch all pending bills, upload them to Firestore, and update local status
  Future<SyncResult> syncPendingBills() async {
    if (!_firestoreService.isFirebaseEnabled) {
      return SyncResult(0);
    }

    final storeId = _firestoreService.getActiveStoreId();

    try {
      // 1. Fetch pending/failed bills
      final pendingHeader = await _billDao.getPendingBills(storeId);
      if (pendingHeader.isEmpty) {
        return SyncResult(0);
      }

      // Assemble bills with items
      final assembledBills = <Bill>[];
      for (final bill in pendingHeader) {
        final items = await _billItemDao.getBillItemsForBill(bill.id);
        assembledBills.add(bill.copyWith(items: items));
      }

      // 2. Batch upload to Firestore
      await _firestoreService.syncPendingBills(assembledBills);

      // 3. Update status locally to synced
      int syncedCount = 0;
      for (final bill in assembledBills) {
        await _billDao.updateBillSyncStatus(bill.id, SyncStatus.synced.name, storeId);
        syncedCount++;
      }

      return SyncResult(syncedCount);
    } catch (e) {
      print('Sync failed: $e');
      rethrow;
    }
  }

  // Get count of pending bills
  Future<int> pendingCount() async {
    final storeId = _firestoreService.getActiveStoreId();
    final pending = await _billDao.getPendingBills(storeId);
    return pending.length;
  }
}
