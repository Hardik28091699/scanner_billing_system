import 'package:equatable/equatable.dart';

class ScanResultModel extends Equatable {
  final String barcode;
  final String format;
  final DateTime scannedAt;

  const ScanResultModel({
    required this.barcode,
    required this.format,
    required this.scannedAt,
  });

  @override
  List<Object?> get props => [barcode, format, scannedAt];
}
