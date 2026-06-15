import 'package:equatable/equatable.dart';

abstract class ScannerEvent extends Equatable {
  const ScannerEvent();
  @override
  List<Object?> get props => [];
}

class ScannerStarted extends ScannerEvent {}
class ScannerStopped extends ScannerEvent {}

class BarcodeDetected extends ScannerEvent {
  final String barcode;
  const BarcodeDetected(this.barcode);
  @override
  List<Object?> get props => [barcode];
}

class ScannerErrorOccurred extends ScannerEvent {
  final String message;
  const ScannerErrorOccurred(this.message);
  @override
  List<Object?> get props => [message];
}
