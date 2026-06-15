import 'package:equatable/equatable.dart';

abstract class SyncState extends Equatable {
  const SyncState();
  @override
  List<Object?> get props => [];
}

class SyncIdle extends SyncState {}

class SyncInProgress extends SyncState {
  final int totalPending;
  final int synced;
  const SyncInProgress({required this.totalPending, required this.synced});
  @override
  List<Object?> get props => [totalPending, synced];
}

class SyncSuccess extends SyncState {
  final int syncedCount;
  final DateTime lastSyncedAt;
  const SyncSuccess(this.syncedCount, this.lastSyncedAt);
  @override
  List<Object?> get props => [syncedCount, lastSyncedAt];
}

class SyncFailure extends SyncState {
  final String message;
  final int pendingCount;
  const SyncFailure(this.message, this.pendingCount);
  @override
  List<Object?> get props => [message, pendingCount];
}
