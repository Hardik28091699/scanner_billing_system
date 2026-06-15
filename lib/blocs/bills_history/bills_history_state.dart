import 'package:equatable/equatable.dart';
import '../../data/models/bill.dart';

abstract class BillsHistoryState extends Equatable {
  const BillsHistoryState();
  @override
  List<Object?> get props => [];
}

class BillsHistoryInitial extends BillsHistoryState {}

class BillsHistoryLoading extends BillsHistoryState {}

class BillsHistorySuccess extends BillsHistoryState {
  final List<Bill> bills;
  final String searchQuery;
  final DateTime? filterFrom;
  final DateTime? filterTo;

  const BillsHistorySuccess(
    this.bills, {
    this.searchQuery = '',
    this.filterFrom,
    this.filterTo,
  });

  @override
  List<Object?> get props => [bills, searchQuery, filterFrom, filterTo];
}

class BillsHistoryFailure extends BillsHistoryState {
  final String message;
  const BillsHistoryFailure(this.message);
  @override
  List<Object?> get props => [message];
}
