import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/bill/bill_bloc.dart';
import '../../../blocs/bill/bill_event.dart';
import '../../../blocs/bill/bill_state.dart';
import '../../../blocs/cart/cart_bloc.dart';
import '../../../blocs/cart/cart_state.dart';
import '../../../blocs/cart/cart_event.dart';
import '../../../core/constants/app_colors.dart';
import 'bill_summary_widget.dart';
import '../bills/bill_detail_screen.dart';

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout Details'),
      ),
      body: BlocConsumer<BillBloc, BillState>(
        listener: (context, state) {
          if (state is BillGenerated) {
            // 1. Clear shopping cart
            context.read<CartBloc>().add(CartCleared());
            
            // 2. Redirect to Invoice printable detail screen, wiping checkout from stack
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => BillDetailScreen(bill: state.bill),
              ),
            );
          } else if (state is BillError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          return BlocBuilder<CartBloc, CartState>(
            builder: (context, cartState) {
              return BillSummaryWidget(
                cartState: cartState,
                isLoading: state is BillGenerating,
                onGenerate: (customerName, customerPhone, paymentMode) {
                  context.read<BillBloc>().add(
                    BillGenerateRequested(
                      cart: cartState,
                      customerName: customerName,
                      customerPhone: customerPhone,
                      paymentMode: paymentMode,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
