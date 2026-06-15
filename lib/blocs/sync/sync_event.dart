import 'package:equatable/equatable.dart';

abstract class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => [];
}

class SyncRequested extends SyncEvent {}         // fired on reconnect by ConnectivityService
class SyncManuallyTriggered extends SyncEvent {} // fired from Settings screen
