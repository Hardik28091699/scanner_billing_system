import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gap/gap.dart';

import '../../../blocs/bill/bill_bloc.dart';
import '../../../blocs/bill/bill_event.dart';
import '../../../blocs/bill/bill_state.dart';
import '../../../data/models/bill.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/currency_formatter.dart';

class BillDetailScreen extends StatelessWidget {
  final Bill bill;

  const BillDetailScreen({super.key, required this.bill});

  void _sharePdf(BuildContext context) {
    context.read<BillBloc>().add(BillPdfRequested(bill));
  }

  @override
  Widget build(BuildContext context) {
    final isSynced = bill.syncStatus == SyncStatus.synced;

    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice #${bill.billNumber}'),
      ),
      body: BlocListener<BillBloc, BillState>(
        listener: (context, state) {
          if (state is BillPdfReady && state.bill.id == bill.id) {
            // Trigger sharing
            Share.shareXFiles(
              [XFile(state.pdfPath)],
              subject: 'Invoice ${bill.billNumber}',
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(bill.billNumber, style: AppTextStyles.h2),
                          Chip(
                            label: Text(
                              isSynced ? 'Synced' : 'Local Only',
                              style: TextStyle(
                                color: isSynced ? Colors.white : AppColors.textPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: isSynced ? AppColors.accent : AppColors.warning.withOpacity(0.25),
                            side: BorderSide.none,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                      const Divider(),
                      const Gap(8),
                      Text(
                        'Date: ${DateFormatter.formatDateTime(bill.createdAt)}',
                        style: AppTextStyles.bodyPrimary,
                      ),
                      const Gap(4),
                      Text(
                        'Payment Method: ${bill.paymentMode?.toUpperCase() ?? "CASH"}',
                        style: AppTextStyles.bodyPrimary,
                      ),
                      if (bill.customerName != null && bill.customerName!.isNotEmpty) ...[
                        const Gap(4),
                        Text(
                          'Customer: ${bill.customerName}',
                          style: AppTextStyles.bodyPrimary,
                        ),
                      ],
                      if (bill.customerPhone != null && bill.customerPhone!.isNotEmpty) ...[
                        const Gap(4),
                        Text(
                          'Phone: ${bill.customerPhone}',
                          style: AppTextStyles.bodyPrimary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Gap(16),

              // Items Table Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Line Items', style: AppTextStyles.title),
                      const Divider(),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: bill.items.length,
                        itemBuilder: (context, index) {
                          final item = bill.items[index];
                          final weightStr = item.netWeight != null
                              ? ' (${item.netWeight!.toStringAsFixed(0)}g)'
                              : '';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.productName}$weightStr',
                                        style: AppTextStyles.bodyPrimary.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        '${CurrencyFormatter.format(item.price)} x ${item.quantity}  (GST ${item.gstRate.toStringAsFixed(0)}%)',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(item.itemTotal),
                                  style: AppTextStyles.robotoCode.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(16),

              // Totals breakdown Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Financial Summary', style: AppTextStyles.title),
                      const Divider(),
                      const Gap(8),
                      
                      // Subtotal row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal', style: AppTextStyles.bodyPrimary),
                          Text(
                            CurrencyFormatter.format(bill.subtotal),
                            style: AppTextStyles.robotoCode.copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                      const Gap(6),

                      // Discount row (if active)
                      if (bill.discountPercent > 0) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Discount (${bill.discountPercent.toStringAsFixed(0)}%)',
                              style: AppTextStyles.bodyPrimary.copyWith(color: AppColors.error),
                            ),
                            Text(
                              '-${CurrencyFormatter.format(bill.discountAmount)}',
                              style: AppTextStyles.robotoCode.copyWith(fontSize: 14, color: AppColors.error),
                            ),
                          ],
                        ),
                        const Gap(6),
                      ],

                      // Taxable amount row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Taxable Amount', style: AppTextStyles.bodyPrimary),
                          Text(
                            CurrencyFormatter.format(bill.taxableAmount),
                            style: AppTextStyles.robotoCode.copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                      const Gap(6),

                      // GST breakdown
                      ...bill.items.map((item) => item.gstRate).toSet().toList().map((rate) {
                        final totalTaxableForRate = bill.items
                            .where((item) => item.gstRate == rate)
                            .fold(0.0, (sum, item) => sum + item.itemTotal) * (1 - bill.discountPercent / 100);
                        final gstAmount = totalTaxableForRate * rate / 100;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('  GST @${rate.toStringAsFixed(0)}%', style: AppTextStyles.bodySecondary),
                              Text(
                                CurrencyFormatter.format(gstAmount),
                                style: AppTextStyles.robotoCode.copyWith(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Gap(4),

                      // Total GST row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('  Total GST', style: AppTextStyles.bodyPrimary.copyWith(fontWeight: FontWeight.bold)),
                          Text(
                            CurrencyFormatter.format(bill.totalGst),
                            style: AppTextStyles.robotoCode.copyWith(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      
                      const Gap(6),
                      const Divider(thickness: 1.5, color: AppColors.divider),
                      const Gap(8),

                      // Grand Total row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('GRAND TOTAL', style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w900)),
                          Text(
                            CurrencyFormatter.format(bill.grandTotal),
                            style: AppTextStyles.grandTotal,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(24),

              // Action buttons: Share & Print
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _sharePdf(context),
                      icon: const Icon(Icons.share),
                      label: const Text('Share PDF'),
                    ),
                  ),
                  const Gap(16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        // Generate PDF file path
                        context.read<BillBloc>().add(BillPdfRequested(bill));
                        // Listen for compilation and trigger print direct layout
                        final bloc = context.read<BillBloc>();
                        late StreamSubscription sub;
                        sub = bloc.stream.listen((state) async {
                          if (state is BillPdfReady && state.bill.id == bill.id) {
                            final bytes = await File(state.pdfPath).readAsBytes();
                            await Printing.layoutPdf(
                              onLayout: (_) => bytes,
                              name: 'Invoice_${bill.billNumber}',
                            );
                            await sub.cancel();
                          }
                        });
                      },
                      icon: const Icon(Icons.print),
                      label: const Text('Print Receipt'),
                    ),
                  ),
                ],
              ),
              const Gap(32),
            ],
          ),
        ),
      ),
    );
  }
}
