import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/remote/product_lookup_service.dart';
import 'scanner_event.dart';
import 'scanner_state.dart';

class ScannerBloc extends Bloc<ScannerEvent, ScannerState> {
  final ProductLookupService _lookupService;

  ScannerBloc(this._lookupService) : super(ScannerIdle()) {
    on<ScannerStarted>((event, emit) => emit(ScannerScanning()));
    on<ScannerStopped>((event, emit) => emit(ScannerIdle()));
    on<BarcodeDetected>(_onBarcodeDetected);
    on<ScannerErrorOccurred>((event, emit) => emit(ScannerError(event.message)));
  }

  Future<void> _onBarcodeDetected(
    BarcodeDetected event,
    Emitter<ScannerState> emit,
  ) async {
    emit(ScannerLoading());
    try {
      final product = await _lookupService.lookupBarcode(event.barcode);
      if (product != null) {
        if (product.stockQty > 0) {
          emit(ScannerProductFound(product));
        } else {
          emit(ScannerProductOutOfStock(product));
        }
      } else {
        emit(ScannerProductNotFound(event.barcode));
      }
    } catch (e) {
      emit(ScannerError(e.toString()));
    }
  }
}
