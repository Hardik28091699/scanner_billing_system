import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../blocs/sync/sync_bloc.dart';
import '../../../blocs/sync/sync_event.dart';
import '../../../blocs/cart/cart_bloc.dart';
import '../../../blocs/cart/cart_state.dart';
import '../../../blocs/bills_history/bills_history_bloc.dart';
import '../../../blocs/bills_history/bills_history_state.dart';
import '../../../blocs/bills_history/bills_history_event.dart';
import '../../../data/models/bill.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/currency_formatter.dart';

import '../scanner/scanner_screen.dart';
import '../scanner/ble_scanner_screen.dart';
import '../cart/cart_screen.dart';
import '../bills/bills_history_screen.dart';
import '../bills/bill_detail_screen.dart';
import '../settings/settings_screen.dart';
import '../inventory/inventory_tab.dart';
import '../../../blocs/inventory/inventory_bloc.dart';
import '../../../blocs/inventory/inventory_event.dart';
import '../../widgets/sync_status_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  StreamSubscription? _connectivitySub;

  void changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    // Auto-trigger sync on network reconnect
    _connectivitySub = ConnectivityService().onReconnect.listen((_) {
      if (mounted) {
        context.read<SyncBloc>().add(SyncRequested());
        context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
      }
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  // Define tabs
  final List<Widget> _tabs = [
    const ScanDashboardTab(),
    const InventoryTab(),
    const BillsHistoryScreen(isTab: true),
    const SettingsScreen(isTab: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ScanBill'),
        actions: [
          const SyncStatusBadge(),
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined, size: 26),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CartScreen()),
                      );
                    },
                  ),
                  if (!state.isEmpty)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: CircleAvatar(
                        radius: 8,
                        backgroundColor: AppColors.error,
                        child: Text(
                          '${state.itemCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const Gap(8),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          // Refresh bills history if switching to history tab
          if (index == 2) {
            context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
          }
          // Refresh inventory if switching to inventory tab
          if (index == 1) {
            context.read<InventoryBloc>().add(LoadInventory());
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Bills',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class ScanDashboardTab extends StatelessWidget {
  const ScanDashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Gap(16),
          // Giant Scanning CTAs section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ScannerScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.white, size: 42),
                          Gap(10),
                          Text(
                            'Camera Scanner',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Scan via camera',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BleScannerScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider, width: 1.5),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bluetooth, color: AppColors.primary, size: 42),
                          Gap(10),
                          Text(
                            'BLE Scanner',
                            style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Connect external scanner',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Gap(24),

          // Recent Activity Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Bills', style: AppTextStyles.h2),
                TextButton(
                  onPressed: () {
                    final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                    if (homeState != null) {
                      homeState.changeTab(1);
                      context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
                    }
                  },
                  child: const Text('View All'),
                )
              ],
            ),
          ),

          // Recent 5 bills List
          BlocBuilder<BillsHistoryBloc, BillsHistoryState>(
            builder: (context, state) {
              if (state is BillsHistoryLoading) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              } else if (state is BillsHistoryFailure) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Error loading history: ${state.message}'),
                  ),
                );
              } else if (state is BillsHistorySuccess) {
                final recent = state.bills.take(5).toList();

                if (recent.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.receipt, size: 48, color: AppColors.textSecondary.withOpacity(0.3)),
                          const Gap(8),
                          Text(
                            'No bills recorded yet.',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recent.length,
                  itemBuilder: (context, index) {
                    final bill = recent[index];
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
                            Text(bill.billNumber, style: AppTextStyles.robotoCode.copyWith(fontWeight: FontWeight.bold)),
                            const Gap(8),
                            Icon(
                              isSynced ? Icons.cloud_done : Icons.cloud_off,
                              size: 14,
                              color: isSynced ? AppColors.accent : AppColors.warning,
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${DateFormatter.formatDateTime(bill.createdAt)} • ${bill.items.length} items',
                          style: AppTextStyles.bodySecondary,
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
          const Gap(32),
        ],
      ),
    );
  }
}
