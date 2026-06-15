import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../../blocs/ble_scanner/ble_scanner_bloc.dart';
import '../../../blocs/ble_scanner/ble_scanner_event.dart';
import '../../../blocs/ble_scanner/ble_scanner_state.dart';
import '../../../blocs/scanner/scanner_bloc.dart';
import '../../../blocs/scanner/scanner_state.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../widgets/ble_device_tile.dart';

class BleScannerScreen extends StatefulWidget {
  const BleScannerScreen({super.key});

  @override
  State<BleScannerScreen> createState() => _BleScannerScreenState();
}

class _BleScannerScreenState extends State<BleScannerScreen> {
  // HID keyboard listener controllers
  final FocusNode _hidFocusNode = FocusNode();
  final TextEditingController _hidTextCtrl = TextEditingController();
  
  String _lastScannedBarcode = '';

  @override
  void initState() {
    super.initState();
    // Start scanning for BLE devices immediately
    context.read<BleScannerBloc>().add(BleScanStarted());
  }

  @override
  void dispose() {
    _hidFocusNode.dispose();
    _hidTextCtrl.dispose();
    super.dispose();
  }

  void _handleHidSubmit(String code) {
    final cleanCode = code.trim();
    if (cleanCode.isNotEmpty) {
      setState(() {
        _lastScannedBarcode = cleanCode;
      });
      // Fire barcode detected in BLE Scanner BLoC
      context.read<BleScannerBloc>().add(BleBarcodeReceived(cleanCode));
    }
    _hidTextCtrl.clear();
    // Re-focus the HID input
    _hidFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    // Keep HID listener focused when tapping empty spaces
    return GestureDetector(
      onTap: () {
        _hidFocusNode.requestFocus();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('External Barcode Scanner'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                context.read<BleScannerBloc>().add(BleScanStarted());
              },
            ),
          ],
        ),
        body: MultiBlocListener(
          listeners: [
            BlocListener<BleScannerBloc, BleScannerState>(
              listener: (context, state) {
                if (state is BleScannerConnected) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Connected to BLE Scanner: ${state.device.platformName}'),
                      backgroundColor: AppColors.accent,
                    ),
                  );
                } else if (state is BleScannerError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
            ),
            BlocListener<ScannerBloc, ScannerState>(
              listener: (context, state) {
                if (state is ScannerProductFound) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Found Product: ${state.product.name}'),
                      backgroundColor: AppColors.accent,
                      duration: const Duration(seconds: 1),
                    ),
                  );
                } else if (state is ScannerProductNotFound) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Product not found for: ${state.barcode}'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                }
              },
            ),
          ],
          child: Stack(
            children: [
              // Hidden TextField to intercept keyboard events (HID scanners)
              Opacity(
                opacity: 0,
                child: SizedBox(
                  width: 1,
                  height: 1,
                  child: TextField(
                    focusNode: _hidFocusNode,
                    controller: _hidTextCtrl,
                    autofocus: true,
                    showCursor: false,
                    onSubmitted: _handleHidSubmit,
                  ),
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HID Status banner
                  Container(
                    width: double.infinity,
                    color: AppColors.primary.withOpacity(0.08),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.keyboard, color: AppColors.primary),
                            const Gap(8),
                            Text('HID Scanner Mode Active', style: AppTextStyles.title.copyWith(color: AppColors.primary)),
                          ],
                        ),
                        const Gap(4),
                        Text(
                          'If your barcode reader is paired as a physical Bluetooth/USB keyboard, scan any barcode now. The app will capture it automatically.',
                          style: AppTextStyles.bodySecondary,
                        ),
                        if (_lastScannedBarcode.isNotEmpty) ...[
                          const Gap(10),
                          Row(
                            children: [
                              Text('Last Scanned: ', style: AppTextStyles.bodyPrimary.copyWith(fontWeight: FontWeight.bold)),
                              Text(_lastScannedBarcode, style: AppTextStyles.robotoCode.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),

                  const Gap(16),
                  
                  // BLE List section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Connect via Bluetooth Low Energy (BLE)', style: AppTextStyles.h2),
                  ),
                  const Gap(8),

                  Expanded(
                    child: BlocBuilder<BleScannerBloc, BleScannerState>(
                      builder: (context, state) {
                        if (state is BleScannerConnecting) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                Gap(16),
                                Text('Connecting to device...'),
                              ],
                            ),
                          );
                        }

                        List<BluetoothDevice> devices = [];
                        if (state is BleScannerScanning) {
                          devices = state.foundDevices;
                        } else if (state is BleScannerConnected) {
                          devices = [state.device];
                        }

                        if (devices.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.bluetooth_searching, size: 48, color: AppColors.textSecondary.withOpacity(0.4)),
                                  const Gap(10),
                                  const Text('Scanning for BLE readers...'),
                                  const Gap(4),
                                  Text(
                                    'Ensure the device is powered on and in pairing mode.',
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: devices.length,
                          itemBuilder: (context, index) {
                            return BleDeviceTile(device: devices[index]);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
