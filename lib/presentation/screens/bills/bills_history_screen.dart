import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../../blocs/bills_history/bills_history_bloc.dart';
import '../../../blocs/bills_history/bills_history_event.dart';
import '../../../blocs/bills_history/bills_history_state.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/bill.dart';
import 'bill_detail_screen.dart';

class BillsHistoryScreen extends StatefulWidget {
  final bool isTab;

  const BillsHistoryScreen({super.key, this.isTab = false});

  @override
  State<BillsHistoryScreen> createState() => _BillsHistoryScreenState();
}

class _BillsHistoryScreenState extends State<BillsHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectDateRange(BuildContext context) async {
    final bloc = context.read<BillsHistoryBloc>();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      bloc.add(
        BillsHistoryDateFiltered(picked.start, picked.end),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        // Search & Filter controls header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search bill #, customer name, phone...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              context.read<BillsHistoryBloc>().add(
                                    const BillsHistorySearchChanged(''),
                                  );
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    context.read<BillsHistoryBloc>().add(
                          BillsHistorySearchChanged(val),
                        );
                  },
                ),
              ),
              const Gap(10),
              IconButton.filledTonal(
                onPressed: () => _selectDateRange(context),
                icon: const Icon(Icons.calendar_month, color: AppColors.primary),
                tooltip: 'Filter by Date Range',
              ),
            ],
          ),
        ),

        // Date range indicator chip if active
        BlocBuilder<BillsHistoryBloc, BillsHistoryState>(
          builder: (context, state) {
            if (state is BillsHistorySuccess && state.filterFrom != null && state.filterTo != null) {
              final rangeStr =
                  '${DateFormatter.formatDate(state.filterFrom!)} - ${DateFormatter.formatDate(state.filterTo!)}';
              return Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                child: Row(
                  children: [
                    InputChip(
                      label: Text(rangeStr),
                      onDeleted: () {
                        context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
                      },
                      deleteIconColor: AppColors.error,
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),

        // List of invoices
        Expanded(
          child: BlocBuilder<BillsHistoryBloc, BillsHistoryState>(
            builder: (context, state) {
              if (state is BillsHistoryLoading) {
                return const Center(child: CircularProgressIndicator());
              } else if (state is BillsHistoryFailure) {
                return Center(
                  child: Text(
                    'Error: ${state.message}',
                    style: const TextStyle(color: AppColors.error),
                  ),
                );
              } else if (state is BillsHistorySuccess) {
                final bills = state.bills;

                if (bills.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 60, color: AppColors.textSecondary.withOpacity(0.3)),
                          const Gap(12),
                          Text(
                            _searchCtrl.text.isNotEmpty || state.filterFrom != null
                                ? 'No matching bills found'
                                : 'No invoices generated yet',
                            style: AppTextStyles.title.copyWith(color: AppColors.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: bills.length,
                  itemBuilder: (context, index) {
                    final bill = bills[index];
                    final isSynced = bill.syncStatus == SyncStatus.synced;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BillDetailScreen(bill: bill),
                            ),
                          );
                        },
                        title: Row(
                          children: [
                            Text(
                              bill.billNumber,
                              style: AppTextStyles.robotoCode.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Gap(8),
                            Icon(
                              isSynced ? Icons.cloud_done : Icons.cloud_off,
                              size: 14,
                              color: isSynced ? AppColors.accent : AppColors.warning,
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${DateFormatter.formatDateTime(bill.createdAt)}',
                              style: AppTextStyles.bodySecondary,
                            ),
                            if (bill.customerName != null)
                              Text(
                                'Client: ${bill.customerName} (${bill.customerPhone ?? "No Phone"})',
                                style: AppTextStyles.bodySecondary,
                              ),
                          ],
                        ),
                        trailing: Text(
                          CurrencyFormatter.format(bill.grandTotal),
                          style: AppTextStyles.billAmount,
                        ),
                      ),
                    );
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );

    if (widget.isTab) {
      return SafeArea(child: content);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bills History'),
      ),
      body: SafeArea(child: content),
    );
  }
}
