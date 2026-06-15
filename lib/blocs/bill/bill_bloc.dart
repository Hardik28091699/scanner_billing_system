import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/bill.dart';
import '../../domain/repositories/bill_repository.dart';
import '../../domain/repositories/product_repository.dart';
import '../../core/utils/pdf_generator.dart';
import 'bill_event.dart';
import 'bill_state.dart';

class BillBloc extends Bloc<BillEvent, BillState> {
  final BillRepository _billRepository;
  final ProductRepository _productRepository;
  final PdfGenerator _pdfGenerator;

  BillBloc(this._billRepository, this._productRepository, this._pdfGenerator) : super(BillInitial()) {
    on<BillGenerateRequested>(_onGenerateRequested);
    on<BillPdfRequested>(_onPdfRequested);
  }

  Future<void> _onGenerateRequested(
    BillGenerateRequested event,
    Emitter<BillState> emit,
  ) async {
    emit(BillGenerating());
    try {
      final bill = Bill(
        id: const Uuid().v4(),
        billNumber: await _billRepository.generateBillNumber(),
        items: event.cart.items,
        subtotal: event.cart.subtotal,
        discountPercent: event.cart.discountPercent,
        discountAmount: event.cart.discountAmount,
        taxableAmount: event.cart.taxableAmount,
        totalGst: event.cart.totalGst,
        grandTotal: event.cart.grandTotal,
        customerName: event.customerName,
        customerPhone: event.customerPhone,
        createdAt: DateTime.now(),
        status: BillStatus.completed,
        syncStatus: SyncStatus.pending,
        paymentMode: event.paymentMode,
      );

      // 1. Save locally (always)
      await _billRepository.saveBillLocally(bill);

      // 2. Decrement stock levels for each item in the product inventory
      for (final item in event.cart.items) {
        final product = await _productRepository.getProductById(item.productId);
        if (product != null) {
          final newQty = (product.stockQty - item.quantity).clamp(0, 999999);
          await _productRepository.updateStock(product.id, newQty);
        }
      }

      // 3. Attempt immediate Firestore sync (if online)
      await _billRepository.trySyncBill(bill);

      emit(BillGenerated(bill));
    } catch (e) {
      emit(BillError(e.toString()));
    }
  }

  Future<void> _onPdfRequested(
    BillPdfRequested event,
    Emitter<BillState> emit,
  ) async {
    try {
      final path = await _pdfGenerator.generate(event.bill);
      emit(BillPdfReady(event.bill, path));
    } catch (e) {
      emit(BillError('PDF generation failed: $e'));
    }
  }
}
