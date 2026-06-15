import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../blocs/sync/sync_bloc.dart';
import '../../../blocs/sync/sync_event.dart';
import '../../../blocs/sync/sync_state.dart';
import '../../../blocs/inventory/inventory_bloc.dart';
import '../../../blocs/inventory/inventory_event.dart';
import '../../../blocs/bills_history/bills_history_bloc.dart';
import '../../../blocs/bills_history/bills_history_event.dart';
import '../../widgets/auth_dialog.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/remote/firestore_service.dart';

class SettingsScreen extends StatefulWidget {
  final bool isTab;

  const SettingsScreen({super.key, this.isTab = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Business Info controllers
  final _businessNameCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _storeIdCtrl = TextEditingController();

  // Settings states
  String _preferredScanner = 'Camera';
  double _defaultGstRate = 18.0;
  bool _isGstInclusive = false;
  
  bool _isLoadingPrefs = true;
  bool _isUserLoggedIn = false;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _checkAuthStatus();
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _gstinCtrl.dispose();
    _addressCtrl.dispose();
    _storeIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _businessNameCtrl.text = prefs.getString('biz_name') ?? '';
      _gstinCtrl.text = prefs.getString('biz_gst') ?? '';
      _addressCtrl.text = prefs.getString('biz_address') ?? '';
      _preferredScanner = prefs.getString('preferred_scanner') ?? 'Camera';
      _defaultGstRate = prefs.getDouble('default_gst') ?? 18.0;
      _isGstInclusive = prefs.getBool('gst_inclusive') ?? false;
      if (!_isUserLoggedIn) {
        _storeIdCtrl.text = prefs.getString('store_id') ?? 'default_store';
        FirestoreService().setCustomStoreId(_storeIdCtrl.text.trim());
      }
      _isLoadingPrefs = false;
    });
  }

  Future<void> _savePreferences() async {
    if (_formKey.currentState!.validate()) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('biz_name', _businessNameCtrl.text.trim());
      await prefs.setString('biz_gst', _gstinCtrl.text.trim());
      await prefs.setString('biz_address', _addressCtrl.text.trim());
      await prefs.setString('preferred_scanner', _preferredScanner);
      await prefs.setDouble('default_gst', _defaultGstRate);
      await prefs.setBool('gst_inclusive', _isGstInclusive);
      
      if (!_isUserLoggedIn) {
        await prefs.setString('store_id', _storeIdCtrl.text.trim());
        FirestoreService().setCustomStoreId(_storeIdCtrl.text.trim());
        
        // Reload inventory & history for the newly set store ID
        if (mounted) {
          context.read<InventoryBloc>().add(LoadInventory());
          context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully!'),
            backgroundColor: AppColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _checkAuthStatus() async {
    final firestore = FirestoreService();
    final prefs = await SharedPreferences.getInstance();
    if (firestore.isFirebaseEnabled) {
      final user = FirebaseAuth.instance.currentUser;
      setState(() {
        _isUserLoggedIn = user != null;
        _userEmail = user?.email;
        if (user != null) {
          _storeIdCtrl.text = user.uid;
          firestore.setCustomStoreId(user.uid);
        } else {
          _storeIdCtrl.text = prefs.getString('store_id') ?? 'default_store';
          firestore.setCustomStoreId(_storeIdCtrl.text.trim());
        }
      });
    } else {
      setState(() {
        _isUserLoggedIn = false;
        _userEmail = null;
        _storeIdCtrl.text = prefs.getString('store_id') ?? 'default_store';
        firestore.setCustomStoreId(_storeIdCtrl.text.trim());
      });
    }
  }

  Future<void> _toggleMockSignIn() async {
    final firestore = FirestoreService();
    final messenger = ScaffoldMessenger.of(context);
    final prefs = await SharedPreferences.getInstance();
    
    if (_isUserLoggedIn) {
      if (firestore.isFirebaseEnabled) {
        await FirebaseAuth.instance.signOut();
      }
      setState(() {
        _isUserLoggedIn = false;
        _userEmail = null;
        _storeIdCtrl.text = prefs.getString('store_id') ?? 'default_store';
        firestore.setCustomStoreId(_storeIdCtrl.text.trim());
      });
      
      // Reload inventory & bills history for guest store
      if (mounted) {
        context.read<InventoryBloc>().add(LoadInventory());
        context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
      }
      return;
    }

    // Show AuthDialog
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const AuthDialog(),
    );

    if (result != null) {
      final email = result['email'] as String;
      final uid = result['uid'] as String;
      
      setState(() {
        _isUserLoggedIn = true;
        _userEmail = email;
        _storeIdCtrl.text = uid;
        firestore.setCustomStoreId(uid);
      });

      // Reload inventory & bills history for new store
      if (mounted) {
        context.read<InventoryBloc>().add(LoadInventory());
        context.read<BillsHistoryBloc>().add(BillsHistoryLoaded());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingPrefs) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final content = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Business profile card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.settingsBusinessInfo, style: AppTextStyles.title),
                    const Divider(),
                    const Gap(10),
                    TextFormField(
                      controller: _businessNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Store Name',
                        prefixIcon: Icon(Icons.storefront),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Business name is required';
                        return null;
                      },
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: _gstinCtrl,
                      decoration: const InputDecoration(
                        labelText: 'GSTIN (Tax registration)',
                        prefixIcon: Icon(Icons.description_outlined),
                        hintText: 'e.g. 22AAAAA0000A1Z5',
                      ),
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Address',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Tax Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tax Rates & Calculations', style: AppTextStyles.title),
                    const Divider(),
                    const Gap(10),
                    DropdownButtonFormField<double>(
                      value: _defaultGstRate,
                      decoration: const InputDecoration(labelText: 'Default Tax Rate (New Products)'),
                      items: const [
                        DropdownMenuItem(value: 0.0, child: Text('0% (Zero Tax)')),
                        DropdownMenuItem(value: 5.0, child: Text('5% (Slab A)')),
                        DropdownMenuItem(value: 12.0, child: Text('12% (Slab B)')),
                        DropdownMenuItem(value: 18.0, child: Text('18% (Standard)')),
                        DropdownMenuItem(value: 28.0, child: Text('28% (Luxury)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _defaultGstRate = val;
                          });
                        }
                      },
                    ),
                    const Gap(12),
                    SwitchListTile(
                      title: const Text('GST Prices are Inclusive'),
                      subtitle: const Text('Check this if catalog item prices already contain GST'),
                      value: _isGstInclusive,
                      onChanged: (val) {
                        setState(() {
                          _isGstInclusive = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Hardware configuration
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.settingsScanner, style: AppTextStyles.title),
                    const Divider(),
                    const Gap(10),
                    DropdownButtonFormField<String>(
                      value: _preferredScanner,
                      decoration: const InputDecoration(labelText: AppStrings.settingsPreferred),
                      items: const [
                        DropdownMenuItem(value: 'Camera', child: Text('Smartphone Camera')),
                        DropdownMenuItem(value: 'BLE', child: Text('External BLE/HID Scanner')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _preferredScanner = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Sync card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cloud Sync Status', style: AppTextStyles.title),
                    const Divider(),
                    const Gap(10),
                    BlocBuilder<SyncBloc, SyncState>(
                      builder: (context, state) {
                        String statusMsg = 'System idle. Cloud features active.';
                        Color statusColor = AppColors.textPrimary;
                        Widget? leadingIcon = const Icon(Icons.cloud_done_outlined, color: AppColors.accent);

                        if (state is SyncInProgress) {
                          statusMsg = 'Syncing pending database records...';
                          leadingIcon = const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        } else if (state is SyncFailure) {
                          statusMsg = 'Last Sync Failed: ${state.message}';
                          statusColor = AppColors.error;
                          leadingIcon = const Icon(Icons.cloud_off_outlined, color: AppColors.error);
                        } else if (state is SyncSuccess) {
                          final dateStr = DateFormat('hh:mm a').format(state.lastSyncedAt);
                          statusMsg = 'Successfully synchronized. Last updated: $dateStr';
                          statusColor = AppColors.accent;
                        }

                        return Column(
                          children: [
                            Row(
                              children: [
                                leadingIcon,
                                const Gap(12),
                                Expanded(
                                  child: Text(
                                    statusMsg,
                                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const Gap(16),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: state is SyncInProgress
                                    ? null
                                    : () {
                                        context.read<SyncBloc>().add(SyncManuallyTriggered());
                                      },
                                icon: const Icon(Icons.sync),
                                label: const Text('Trigger Manual Sync Now'),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Gap(16),

            // Cloud account auth card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Account Info', style: AppTextStyles.title),
                    const Divider(),
                    const Gap(10),
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: _isUserLoggedIn 
                              ? AppColors.primary.withValues(alpha: 0.1) 
                              : AppColors.textSecondary.withValues(alpha: 0.1),
                          child: Icon(
                            _isUserLoggedIn ? Icons.person : Icons.person_outline,
                            color: _isUserLoggedIn ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isUserLoggedIn ? 'Signed In' : 'Offline Guest Mode',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _userEmail ?? 'Local data will sync once signed in.',
                                style: AppTextStyles.bodySecondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(16),
                    TextFormField(
                      controller: _storeIdCtrl,
                      enabled: !_isUserLoggedIn,
                      decoration: InputDecoration(
                        labelText: 'Store Identifier (Store ID)',
                        prefixIcon: const Icon(Icons.store),
                        helperText: _isUserLoggedIn 
                            ? 'Logged-in user UID is your active Store ID' 
                            : 'Set custom ID to separate inventory store-wise offline',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Store ID is required';
                        }
                        return null;
                      },
                    ),
                    const Gap(16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _toggleMockSignIn,
                        icon: Icon(_isUserLoggedIn ? Icons.logout : Icons.login),
                        label: Text(_isUserLoggedIn ? 'Log Out' : 'Sign In with Cloud'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isUserLoggedIn ? AppColors.error : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Gap(24),

            // Main Save preferences button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _savePreferences,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: const Text(
                  'SAVE CONFIGURATION',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                ),
              ),
            ),
            const Gap(32),
          ],
        ),
      ),
    );

    if (widget.isTab) {
      return SafeArea(child: content);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.settingsTitle),
      ),
      body: SafeArea(child: content),
    );
  }
}
