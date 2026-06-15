import 'package:equatable/equatable.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BleScannerState extends Equatable {
  const BleScannerState();
  @override
  List<Object?> get props => [];
}

class BleScannerIdle extends BleScannerState {}

class BleScannerScanning extends BleScannerState {
  final List<BluetoothDevice> foundDevices;
  const BleScannerScanning({this.foundDevices = const []});
  @override
  List<Object?> get props => [foundDevices];
}

class BleScannerConnecting extends BleScannerState {}

class BleScannerConnected extends BleScannerState {
  final BluetoothDevice device;
  const BleScannerConnected(this.device);
  @override
  List<Object?> get props => [device.remoteId];
}

class BleScannerDisconnected extends BleScannerState {}

class BleScannerError extends BleScannerState {
  final String message;
  const BleScannerError(this.message);
  @override
  List<Object?> get props => [message];
}
