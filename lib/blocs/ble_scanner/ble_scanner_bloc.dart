import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../scanner/scanner_bloc.dart';
import '../scanner/scanner_event.dart';
import 'ble_scanner_event.dart';
import 'ble_scanner_state.dart';

class BleScannerBloc extends Bloc<BleScannerEvent, BleScannerState> {
  final ScannerBloc _scannerBloc;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionStateSubscription;
  final List<StreamSubscription> _charNotificationSubscriptions = [];

  BleScannerBloc(this._scannerBloc) : super(BleScannerIdle()) {
    on<BleScanStarted>(_onScanStarted);
    on<BleScanStopped>(_onScanStopped);
    on<BleDeviceSelected>(_onDeviceSelected);
    on<BleDeviceDisconnected>(_onDeviceDisconnected);
    on<BleBarcodeReceived>(_onBarcodeReceived);
  }

  Future<void> _onScanStarted(BleScanStarted event, Emitter<BleScannerState> emit) async {
    emit(const BleScannerScanning());
    await _scanSubscription?.cancel();

    try {
      // Start scanning
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
      
      // Accumulate unique found devices
      final foundDevices = <BluetoothDevice>[];
      
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          if (!foundDevices.any((d) => d.remoteId == r.device.remoteId)) {
            foundDevices.add(r.device);
            add(BleScanStarted()); // Trigger state rebuild
          }
        }
      });
      
      // Emit scanner scanning with the accumulated unique devices
      emit(BleScannerScanning(foundDevices: List.unmodifiable(foundDevices)));
    } catch (e) {
      emit(BleScannerError('Failed to start scan: $e'));
    }
  }

  Future<void> _onScanStopped(BleScanStopped event, Emitter<BleScannerState> emit) async {
    await _scanSubscription?.cancel();
    await FlutterBluePlus.stopScan();
    emit(BleScannerIdle());
  }

  Future<void> _onDeviceSelected(BleDeviceSelected event, Emitter<BleScannerState> emit) async {
    emit(BleScannerConnecting());
    
    // Stop scanning first
    await _scanSubscription?.cancel();
    await FlutterBluePlus.stopScan();

    try {
      final device = event.device;
      await device.connect(timeout: const Duration(seconds: 10));
      emit(BleScannerConnected(device));

      // Listen for disconnection state changes
      await _connectionStateSubscription?.cancel();
      _connectionStateSubscription = device.connectionState.listen((connectionState) {
        if (connectionState == BluetoothConnectionState.disconnected) {
          add(BleDeviceDisconnected());
        }
      });

      // Clear previous notifications
      for (final sub in _charNotificationSubscriptions) {
        await sub.cancel();
      }
      _charNotificationSubscriptions.clear();

      // Discover services & look for notification characteristics
      final services = await device.discoverServices();
      for (final service in services) {
        for (final characteristic in service.characteristics) {
          if (characteristic.properties.notify) {
            await characteristic.setNotifyValue(true);
            final sub = characteristic.onValueReceived.listen((value) {
              final barcode = String.fromCharCodes(value).trim();
              if (barcode.isNotEmpty) {
                add(BleBarcodeReceived(barcode));
              }
            });
            _charNotificationSubscriptions.add(sub);
          }
        }
      }
    } catch (e) {
      emit(BleScannerError('Connection failed: $e'));
    }
  }

  Future<void> _onDeviceDisconnected(BleDeviceDisconnected event, Emitter<BleScannerState> emit) async {
    await _connectionStateSubscription?.cancel();
    for (final sub in _charNotificationSubscriptions) {
      await sub.cancel();
    }
    _charNotificationSubscriptions.clear();
    emit(BleScannerDisconnected());
  }

  void _onBarcodeReceived(BleBarcodeReceived event, Emitter<BleScannerState> emit) {
    // Forward the barcode to ScannerBloc for product lookup
    _scannerBloc.add(BarcodeDetected(event.barcode));
  }

  @override
  Future<void> close() async {
    await _scanSubscription?.cancel();
    await _connectionStateSubscription?.cancel();
    for (final sub in _charNotificationSubscriptions) {
      await sub.cancel();
    }
    await FlutterBluePlus.stopScan();
    return super.close();
  }
}
