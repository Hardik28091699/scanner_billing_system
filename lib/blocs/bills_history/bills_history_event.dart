import 'package:equatable/equatable.dart';

abstract class BillsHistoryEvent extends Equatable {
  const BillsHistoryEvent();
  @override
  List<Object?> get props => [];
}

class BillsHistoryLoaded extends BillsHistoryEvent {}

class BillsHistorySearchChanged extends BillsHistoryEvent {
  final String query;
  const BillsHistorySearchChanged(this.query);
  @override
  List<Object?> get props => [query];
}

class BillsHistoryDateFiltered extends BillsHistoryEvent {
  final DateTime from;
  final DateTime to;
  const BillsHistoryDateFiltered(this.from, this.to);
  @override
  List<Object?> get props => [from, to];
}
