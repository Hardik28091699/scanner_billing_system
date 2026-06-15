import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/cart/cart_bloc.dart';
import '../../blocs/cart/cart_event.dart';
import '../../blocs/cart/cart_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

class GstDiscountPanel extends StatefulWidget {
  const GstDiscountPanel({super.key});

  @override
  State<GstDiscountPanel> createState() => _GstDiscountPanelState();
}

class _GstDiscountPanelState extends State<GstDiscountPanel> {
  final TextEditingController _discountController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final currentDiscount = context.read<CartBloc>().state.discountPercent;
    _discountController.text = currentDiscount > 0 ? currentDiscount.toStringAsFixed(0) : '';
  }

  @override
  void dispose() {
    _discountController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onDiscountChanged(String val) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final percent = double.tryParse(val) ?? 0.0;
      context.read<CartBloc>().add(CartDiscountChanged(percent));
    });
  }

  void _applyPresetDiscount(double percent) {
    _discountController.text = percent > 0 ? percent.toStringAsFixed(0) : '';
    context.read<CartBloc>().add(CartDiscountChanged(percent));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.percent, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text('Apply Order Discount', style: AppTextStyles.title),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _discountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Discount %',
                          suffixText: '%',
                          hintText: '0',
                        ),
                        onChanged: _onDiscountChanged,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [0.0, 5.0, 10.0, 15.0].map((preset) {
                          final isSelected = state.discountPercent == preset;
                          return ChoiceChip(
                            label: Text('${preset.toStringAsFixed(0)}%'),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) _applyPresetDiscount(preset);
                            },
                            selectedColor: AppColors.primary.withOpacity(0.15),
                            checkmarkColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.primary : AppColors.textSecondary,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
