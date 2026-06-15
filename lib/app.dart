import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'data/local/database_helper.dart';
import 'data/local/daos/product_dao.dart';
import 'data/local/daos/bill_dao.dart';
import 'data/local/daos/bill_item_dao.dart';
import 'data/remote/firestore_service.dart';
import 'data/remote/product_lookup_service.dart';
import 'domain/repositories/bill_repository.dart';
import 'domain/repositories/product_repository.dart';
import 'core/services/sync_service.dart';
import 'core/utils/pdf_generator.dart';

import 'blocs/cart/cart_bloc.dart';
import 'blocs/scanner/scanner_bloc.dart';
import 'blocs/ble_scanner/ble_scanner_bloc.dart';
import 'blocs/bill/bill_bloc.dart';
import 'blocs/bills_history/bills_history_bloc.dart';
import 'blocs/bills_history/bills_history_event.dart';
import 'blocs/sync/sync_bloc.dart';
import 'blocs/inventory/inventory_bloc.dart';
import 'blocs/inventory/inventory_event.dart';

import 'presentation/screens/home/home_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    // Instantiate services and repos once
    final db = DatabaseHelper.instance;
    final productDao = ProductDao(db);
    final billDao = BillDao(db);
    final billItemDao = BillItemDao(db);
    final firestoreService = FirestoreService();
    
    final lookupService = ProductLookupService(productDao, firestoreService);
    final productRepo = ProductRepository(productDao, lookupService, firestoreService);
    final billRepo = BillRepository(billDao, billItemDao, firestoreService);
    final syncService = SyncService(billDao, firestoreService);
    final pdfGen = PdfGenerator();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ProductRepository>(create: (_) => productRepo),
        RepositoryProvider<BillRepository>(create: (_) => billRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>(create: (_) => CartBloc()),
          BlocProvider<ScannerBloc>(create: (_) => ScannerBloc(lookupService)),
          BlocProvider<BleScannerBloc>(
            create: (ctx) => BleScannerBloc(ctx.read<ScannerBloc>()),
          ),
          BlocProvider<BillBloc>(
            create: (_) => BillBloc(billRepo, productRepo, pdfGen),
          ),
          BlocProvider<BillsHistoryBloc>(
            create: (_) => BillsHistoryBloc(billRepo)..add(BillsHistoryLoaded()),
          ),
          BlocProvider<SyncBloc>(
            create: (_) => SyncBloc(syncService),
          ),
          BlocProvider<InventoryBloc>(
            create: (_) => InventoryBloc(productRepo)..add(LoadInventory()),
          ),
        ],
        child: MaterialApp(
          title: 'ScanBill',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
