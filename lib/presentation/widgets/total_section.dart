import 'package:flutter/material.dart';
import '../../blocs/cart/cart_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';

class TotalSection extends StatelessWidget {
  final CartState cartState;

  const TotalSection({super.key, required this.cartState});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subtotal row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Subtotal', style: AppTextStyles.bodyPrimary),
            Text(
              CurrencyFormatter.format(cartState.subtotal),
              style: AppTextStyles.robotoCode.copyWith(fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Discount row (if active)
        if (cartState.discountPercent > 0) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Discount (${cartState.discountPercent.toStringAsFixed(0)}%)',
                style: AppTextStyles.bodyPrimary.copyWith(color: AppColors.error),
              ),
              Text(
                '-${CurrencyFormatter.format(cartState.discountAmount)}',
                style: AppTextStyles.robotoCode.copyWith(fontSize: 14, color: AppColors.error),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],

        // Taxable amount row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Taxable Amount', style: AppTextStyles.bodyPrimary),
            Text(
              CurrencyFormatter.format(cartState.taxableAmount),
              style: AppTextStyles.robotoCode.copyWith(fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 6),

        const Divider(color: AppColors.divider),
        const SizedBox(height: 4),

        // GST breakdown label
        Text(
          'GST BREAKDOWN',
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),

        // GST Rates breakdown list
        ...cartState.gstBreakdown.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('  GST @${entry.key.toStringAsFixed(0)}%', style: AppTextStyles.bodySecondary),
                Text(
                  CurrencyFormatter.format(entry.value),
                  style: AppTextStyles.robotoCode.copyWith(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 2),

        // Total GST row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('  Total GST', style: AppTextStyles.bodyPrimary.copyWith(fontWeight: FontWeight.bold)),
            Text(
              CurrencyFormatter.format(cartState.totalGst),
              style: AppTextStyles.robotoCode.copyWith(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        
        const SizedBox(height: 6),
        const Divider(thickness: 1.5, color: AppColors.divider),
        const SizedBox(height: 8),

        // Grand Total row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('GRAND TOTAL', style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w900)),
            Text(
              CurrencyFormatter.format(cartState.grandTotal),
              style: AppTextStyles.grandTotal,
            ),
          ],
        ),
      ],
    );
  }
}
