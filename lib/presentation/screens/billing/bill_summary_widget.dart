import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../blocs/cart/cart_state.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../widgets/total_section.dart';

class BillSummaryWidget extends StatefulWidget {
  final CartState cartState;
  final bool isLoading;
  final Function(String? customerName, String? customerPhone, String paymentMode) onGenerate;

  const BillSummaryWidget({
    super.key,
    required this.cartState,
    required this.isLoading,
    required this.onGenerate,
  });

  @override
  State<BillSummaryWidget> createState() => _BillSummaryWidgetState();
}

class _BillSummaryWidgetState extends State<BillSummaryWidget> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _paymentMode = 'cash'; // Default payment mode

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onGeneratePressed() {
    if (_formKey.currentState!.validate()) {
      widget.onGenerate(
        _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : null,
        _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        _paymentMode,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bill Number header placeholder
            Card(
              color: AppColors.primary.withOpacity(0.05),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.receipt, color: AppColors.primary),
                    Gap(10),
                    Text(
                      'Draft Bill Summary',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Customer details inputs
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Details (Optional)', style: AppTextStyles.title),
                    const Gap(12),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Customer Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Customer Phone',
                        prefixIcon: Icon(Icons.phone_outlined),
                        hintText: 'e.g. 9876543210',
                      ),
                      validator: (val) {
                        if (val != null && val.trim().isNotEmpty) {
                          if (val.trim().length < 10) return 'Enter valid phone number';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Payment Mode selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Payment Method', style: AppTextStyles.title),
                    const Gap(12),
                    Row(
                      children: [
                        _buildPaymentOption('cash', 'Cash', Icons.money),
                        const Gap(8),
                        _buildPaymentOption('upi', 'UPI', Icons.qr_code_2),
                        const Gap(8),
                        _buildPaymentOption('card', 'Card', Icons.credit_card),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Totals breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TotalSection(cartState: widget.cartState),
              ),
            ),
            const Gap(24),

            // Proceed Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: widget.isLoading ? null : _onGeneratePressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: widget.isLoading
                    ? const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white))
                    : const Text(
                        'GENERATE INVOICE',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const Gap(32),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String value, String label, IconData icon) {
    final isSelected = _paymentMode == value;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _paymentMode = value;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.divider,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? AppColors.primary : AppColors.textSecondary),
              const Gap(4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
