import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/sync_service.dart';
import 'sync_event.dart';
import 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final SyncService _syncService;

  SyncBloc(this._syncService) : super(SyncIdle()) {
    on<SyncRequested>(_onSyncRequested);
    on<SyncManuallyTriggered>(_onSyncRequested);
  }

  Future<void> _onSyncRequested(SyncEvent event, Emitter<SyncState> emit) async {
    final pendingCount = await _syncService.pendingCount();
    
    // If nothing to sync and it's an automated check, just stay idle/success
    if (pendingCount == 0 && event is SyncRequested) {
      emit(SyncSuccess(0, DateTime.now()));
      return;
    }

    emit(SyncInProgress(totalPending: pendingCount, synced: 0));
    try {
      final result = await _syncService.syncPendingBills();
      emit(SyncSuccess(result.syncedCount, DateTime.now()));
    } catch (e) {
      final remainingCount = await _syncService.pendingCount();
      emit(SyncFailure(e.toString(), remainingCount));
    }
  }
}
