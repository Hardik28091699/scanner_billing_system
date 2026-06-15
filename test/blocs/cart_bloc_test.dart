import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:scanner_billing/data/models/product.dart';
import 'package:scanner_billing/data/models/bill_item.dart';
import 'package:scanner_billing/blocs/cart/cart_bloc.dart';
import 'package:scanner_billing/blocs/cart/cart_event.dart';
import 'package:scanner_billing/blocs/cart/cart_state.dart';

void main() {
  late Product mockProduct;
  late BillItem mockBillItem;

  setUp(() {
    mockProduct = Product(
      id: 'prod-123',
      barcode: '8901058863618',
      name: 'Maggi Noodles 70g',
      price: 14.0,
      netWeight: 70.0,
      unit: 'g',
      brand: 'Nestle',
      category: 'Food',
      gstRate: 18.0,
      stockQty: 100,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    mockBillItem = const BillItem(
      id: 'item-123',
      billId: '',
      productId: 'prod-123',
      productName: 'Maggi Noodles 70g',
      price: 14.0,
      quantity: 1,
      netWeight: 70.0,
      gstRate: 18.0,
      itemTotal: 14.0,
    );
  });

  group('CartBloc Unit Tests', () {
    blocTest<CartBloc, CartState>(
      'emits updated items when CartItemAdded',
      build: () => CartBloc(),
      act: (bloc) => bloc.add(CartItemAdded(mockProduct)),
      expect: () => [
        isA<CartState>().having((s) => s.items.length, 'items count', 1),
      ],
      verify: (bloc) {
        expect(bloc.state.items.first.productId, equals('prod-123'));
        expect(bloc.state.items.first.quantity, equals(1));
        expect(bloc.state.subtotal, equals(14.0));
      },
    );

    blocTest<CartBloc, CartState>(
      'increments quantity for duplicate product',
      build: () => CartBloc(),
      seed: () => CartState(items: [mockBillItem]),
      act: (bloc) => bloc.add(CartItemAdded(mockProduct)),
      expect: () => [
        isA<CartState>().having((s) => s.items.first.quantity, 'quantity', 2),
      ],
      verify: (bloc) {
        expect(bloc.state.items.first.quantity, equals(2));
        expect(bloc.state.subtotal, equals(28.0));
      },
    );

    blocTest<CartBloc, CartState>(
      'removes item when CartItemRemoved is dispatched',
      build: () => CartBloc(),
      seed: () => CartState(items: [mockBillItem]),
      act: (bloc) => bloc.add(const CartItemRemoved('prod-123')),
      expect: () => [
        const CartState(items: [], discountPercent: 0.0),
      ],
    );

    blocTest<CartBloc, CartState>(
      'updates quantity and calculates total correctly',
      build: () => CartBloc(),
      seed: () => CartState(items: [mockBillItem]),
      act: (bloc) => bloc.add(const CartQuantityUpdated('prod-123', 5)),
      expect: () => [
        isA<CartState>().having((s) => s.items.first.quantity, 'quantity', 5),
      ],
      verify: (bloc) {
        expect(bloc.state.subtotal, equals(70.0));
      },
    );

    blocTest<CartBloc, CartState>(
      'applies discount and calculates grand total and GST breakdown',
      build: () => CartBloc(),
      seed: () => CartState(items: [mockBillItem]),
      act: (bloc) => bloc.add(const CartDiscountChanged(10.0)),
      expect: () => [
        isA<CartState>().having((s) => s.discountPercent, 'discount', 10.0),
      ],
      verify: (bloc) {
        // subtotal = 14.0
        // discount (10%) = 1.40
        // taxable = 12.60
        // GST (18%) = 12.60 * 18% = 2.268
        // grandTotal = 12.60 + 2.268 = 14.868
        expect(bloc.state.discountAmount, equals(1.40));
        expect(bloc.state.taxableAmount, equals(12.60));
        expect(bloc.state.totalGst, closeTo(2.268, 0.001));
        expect(bloc.state.grandTotal, closeTo(14.868, 0.001));
      },
    );

    blocTest<CartBloc, CartState>(
      'clamps discount percent between 0.0 and 100.0',
      build: () => CartBloc(),
      act: (bloc) => bloc.add(const CartDiscountChanged(120.0)),
      expect: () => [
        const CartState(items: [], discountPercent: 100.0),
      ],
    );
  });
}
