import 'package:equatable/equatable.dart';
import '../../data/models/product.dart';

abstract class ScannerState extends Equatable {
  const ScannerState();
  @override
  List<Object?> get props => [];
}

class ScannerIdle extends ScannerState {}
class ScannerScanning extends ScannerState {}

class ScannerProductFound extends ScannerState {
  final Product product;
  const ScannerProductFound(this.product);
  @override
  List<Object?> get props => [product];
}

class ScannerProductOutOfStock extends ScannerState {
  final Product product;
  const ScannerProductOutOfStock(this.product);
  @override
  List<Object?> get props => [product];
}

class ScannerProductNotFound extends ScannerState {
  final String barcode;
  const ScannerProductNotFound(this.barcode);
  @override
  List<Object?> get props => [barcode];
}

class ScannerLoading extends ScannerState {}   // while looking up barcode

class ScannerError extends ScannerState {
  final String message;
  const ScannerError(this.message);
  @override
  List<Object?> get props => [message];
}
