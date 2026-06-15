import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/bill.dart';
import '../../domain/repositories/bill_repository.dart';
import 'bills_history_event.dart';
import 'bills_history_state.dart';

class BillsHistoryBloc extends Bloc<BillsHistoryEvent, BillsHistoryState> {
  final BillRepository _billRepository;
  List<Bill> _allBills = [];
  String _currentQuery = '';
  DateTime? _currentFrom;
  DateTime? _currentTo;

  BillsHistoryBloc(this._billRepository) : super(BillsHistoryInitial()) {
    on<BillsHistoryLoaded>(_onLoaded);
    on<BillsHistorySearchChanged>(_onSearchChanged);
    on<BillsHistoryDateFiltered>(_onDateFiltered);
  }

  Future<void> _onLoaded(
    BillsHistoryLoaded event,
    Emitter<BillsHistoryState> emit,
  ) async {
    emit(BillsHistoryLoading());
    try {
      _allBills = await _billRepository.getBillsHistory();
      _applyFilters(emit);
    } catch (e) {
      emit(BillsHistoryFailure(e.toString()));
    }
  }

  void _onSearchChanged(
    BillsHistorySearchChanged event,
    Emitter<BillsHistoryState> emit,
  ) {
    _currentQuery = event.query.trim().toLowerCase();
    _applyFilters(emit);
  }

  void _onDateFiltered(
    BillsHistoryDateFiltered event,
    Emitter<BillsHistoryState> emit,
  ) {
    _currentFrom = event.from;
    _currentTo = event.to;
    _applyFilters(emit);
  }

  void _applyFilters(Emitter<BillsHistoryState> emit) {
    var filtered = _allBills;

    // Apply search query
    if (_currentQuery.isNotEmpty) {
      filtered = filtered.where((bill) {
        final numberMatch = bill.billNumber.toLowerCase().contains(_currentQuery);
        final nameMatch = bill.customerName?.toLowerCase().contains(_currentQuery) ?? false;
        final phoneMatch = bill.customerPhone?.toLowerCase().contains(_currentQuery) ?? false;
        return numberMatch || nameMatch || phoneMatch;
      }).toList();
    }

    // Apply date filter
    if (_currentFrom != null && _currentTo != null) {
      // Set from to start of day and to to end of day
      final fromDate = DateTime(_currentFrom!.year, _currentFrom!.month, _currentFrom!.day);
      final toDate = DateTime(_currentTo!.year, _currentTo!.month, _currentTo!.day, 23, 59, 59, 999);

      filtered = filtered.where((bill) {
        return bill.createdAt.isAfter(fromDate) && bill.createdAt.isBefore(toDate);
      }).toList();
    }

    emit(BillsHistorySuccess(
      filtered,
      searchQuery: _currentQuery,
      filterFrom: _currentFrom,
      filterTo: _currentTo,
    ));
  }
}
