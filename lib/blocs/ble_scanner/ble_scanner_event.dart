import 'package:equatable/equatable.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BleScannerEvent extends Equatable {
  const BleScannerEvent();
  @override
  List<Object?> get props => [];
}

class BleScanStarted extends BleScannerEvent {}   // scan for nearby BLE devices
class BleScanStopped extends BleScannerEvent {}

class BleDeviceSelected extends BleScannerEvent {
  final BluetoothDevice device;
  const BleDeviceSelected(this.device);
  @override
  List<Object?> get props => [device.remoteId];
}

class BleDeviceDisconnected extends BleScannerEvent {}

// Fired when the paired BLE scanner emits a barcode via HID/notification
class BleBarcodeReceived extends BleScannerEvent {
  final String barcode;
  const BleBarcodeReceived(this.barcode);
  @override
  List<Object?> get props => [barcode];
}
