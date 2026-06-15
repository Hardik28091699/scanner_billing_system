import 'package:equatable/equatable.dart';
import '../../data/models/bill.dart';

abstract class BillState extends Equatable {
  const BillState();
  @override
  List<Object?> get props => [];
}

class BillInitial extends BillState {}

class BillGenerating extends BillState {}

class BillGenerated extends BillState {
  final Bill bill;
  const BillGenerated(this.bill);
  @override
  List<Object?> get props => [bill];
}

class BillPdfReady extends BillState {
  final Bill bill;
  final String pdfPath;
  const BillPdfReady(this.bill, this.pdfPath);
  @override
  List<Object?> get props => [bill.id, pdfPath];
}

class BillError extends BillState {
  final String message;
  const BillError(this.message);
  @override
  List<Object?> get props => [message];
}
