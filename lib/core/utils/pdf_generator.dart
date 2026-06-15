import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../data/models/bill.dart';

class PdfGenerator {
  Future<String> generate(Bill bill) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd Jun 2026 HH:mm'); // Matches user year/format
    final dateStr = dateFormat.format(bill.createdAt);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll57.copyWith(
          marginTop: 5 * PdfPageFormat.mm,
          marginBottom: 5 * PdfPageFormat.mm,
          marginLeft: 5 * PdfPageFormat.mm,
          marginRight: 5 * PdfPageFormat.mm,
        ),
        build: (pw.Context context) {
          // Compute GST breakdown for formatting
          final gstRates = bill.items.map((item) => item.gstRate).toSet().toList()..sort();

          return pw.Container(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'SCANBILL',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'Invoice: ${bill.billNumber}',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'Date: $dateStr',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    '============================',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                
                // Table Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        'Item',
                        style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Text(
                      'Qty',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Text(
                      'Amount',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                pw.Text(
                  '----------------------------',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                
                // Line Items
                ...bill.items.map((item) {
                  final weightStr = item.netWeight != null 
                      ? ' ${item.netWeight!.toStringAsFixed(0)}g' 
                      : '';
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 1),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '${item.productName}$weightStr',
                            style: const pw.TextStyle(fontSize: 7),
                          ),
                        ),
                        pw.Text(
                          '${item.quantity}',
                          style: const pw.TextStyle(fontSize: 7),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Text(
                          'Rs.${item.itemTotal.toStringAsFixed(2)}',
                          style: const pw.TextStyle(fontSize: 7),
                        ),
                      ],
                    ),
                  );
                }),
                
                pw.Text(
                  '----------------------------',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                
                // Subtotal
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal', style: const pw.TextStyle(fontSize: 7)),
                    pw.Text('Rs.${bill.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 7)),
                  ],
                ),
                
                // Discount (if any)
                if (bill.discountPercent > 0)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Discount (${bill.discountPercent.toStringAsFixed(0)}%)',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      pw.Text(
                        '-Rs.${bill.discountAmount.toStringAsFixed(2)}',
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                
                // Taxable
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Taxable', style: const pw.TextStyle(fontSize: 7)),
                    pw.Text('Rs.${bill.taxableAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 7)),
                  ],
                ),

                // GST breakdown per rate
                ...gstRates.map((rate) {
                  final rateItems = bill.items.where((i) => i.gstRate == rate);
                  final rateSubtotal = rateItems.fold(0.0, (sum, i) => sum + i.itemTotal);
                  final rateTaxable = rateSubtotal * (1 - bill.discountPercent / 100);
                  final rateGst = rateTaxable * rate / 100;
                  
                  return pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('GST @${rate.toStringAsFixed(0)}%', style: const pw.TextStyle(fontSize: 7)),
                      pw.Text('Rs.${rateGst.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 7)),
                    ],
                  );
                }),
                
                // Grand Total
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'GRAND TOTAL',
                      style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      'Rs.${bill.grandTotal.toStringAsFixed(2)}',
                      style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                
                pw.Center(
                  child: pw.Text(
                    '============================',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Text(
                  'Payment: ${bill.paymentMode?.toUpperCase() ?? 'CASH'}',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                if (bill.customerName != null && bill.customerName!.isNotEmpty)
                  pw.Text(
                    'Customer: ${bill.customerName}',
                    style: const pw.TextStyle(fontSize: 7),
                  ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text(
                    'Thank you for shopping!',
                    style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    '============================',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Save locally
    final output = await getTemporaryDirectory();
    final file = File('${output.path}/bill_${bill.billNumber}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file.path;
  }
}
