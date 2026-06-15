import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../../blocs/cart/cart_bloc.dart';
import '../../../blocs/cart/cart_state.dart';
import '../../../blocs/cart/cart_event.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../widgets/total_section.dart';
import '../../widgets/gst_discount_panel.dart';
import '../billing/billing_screen.dart';
import 'cart_item_tile.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        actions: [
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              if (state.isEmpty) return const SizedBox.shrink();
              return TextButton.icon(
                icon: const Icon(Icons.delete_sweep, color: AppColors.error, size: 20),
                label: const Text('Clear', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                onPressed: () {
                  context.read<CartBloc>().add(CartCleared());
                },
              );
            },
          ),
          const Gap(8),
        ],
      ),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          if (state.isEmpty) {
            return const EmptyCartWidget();
          }

          return Column(
            children: [
              // Scrollable list of items
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  itemCount: state.items.length,
                  itemBuilder: (context, i) {
                    final item = state.items[i];
                    return Dismissible(
                      key: ValueKey<String>(item.productId),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: AppColors.error,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        context.read<CartBloc>().add(CartItemRemoved(item.productId));
                      },
                      child: CartItemTile(
                        item: item,
                        onQuantityChanged: (qty) {
                          context.read<CartBloc>().add(CartQuantityUpdated(item.productId, qty));
                        },
                        onRemove: () {
                          context.read<CartBloc>().add(CartItemRemoved(item.productId));
                        },
                      ),
                    );
                  },
                ),
              ),

              // Bottom totals and actions card
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.cardBg,
                  border: Border(
                    top: BorderSide(color: AppColors.divider, width: 1.5),
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: SafeArea(
                  child: Column(
                    children: [
                      const GstDiscountPanel(),
                      const Gap(12),
                      TotalSection(cartState: state),
                      const Gap(16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const BillingScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'PROCEED TO CHECKOUT',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class EmptyCartWidget extends StatelessWidget {
  const EmptyCartWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: AppColors.textSecondary.withOpacity(0.25),
            ),
            const Gap(16),
            Text(
              'Your cart is empty',
              style: AppTextStyles.h2,
            ),
            const Gap(8),
            Text(
              'Scan items using the camera or paired BLE barcode reader to populate products.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
            const Gap(24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Scanner'),
            ),
          ],
        ),
      ),
    );
  }
}
