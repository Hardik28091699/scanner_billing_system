import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../../blocs/ble_scanner/ble_scanner_bloc.dart';
import '../../blocs/ble_scanner/ble_scanner_event.dart';
import '../../blocs/ble_scanner/ble_scanner_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

class BleDeviceTile extends StatelessWidget {
  final BluetoothDevice device;

  const BleDeviceTile({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    final name = device.platformName.isNotEmpty ? device.platformName : 'Unknown Scanner Device';
    final macAddress = device.remoteId.str;

    return BlocBuilder<BleScannerBloc, BleScannerState>(
      builder: (context, state) {
        bool isConnecting = state is BleScannerConnecting;
        bool isConnected = state is BleScannerConnected && state.device.remoteId == device.remoteId;

        IconData iconData = Icons.bluetooth;
        Color iconColor = AppColors.textSecondary;
        Widget? trailing;

        if (isConnected) {
          iconData = Icons.bluetooth_connected;
          iconColor = AppColors.accent;
          trailing = const Icon(Icons.check_circle, color: AppColors.accent);
        } else if (isConnecting) {
          trailing = const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        } else {
          trailing = const Icon(Icons.chevron_right, color: AppColors.divider);
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isConnected 
                  ? AppColors.accent.withOpacity(0.1) 
                  : AppColors.surface,
              child: Icon(iconData, color: iconColor),
            ),
            title: Text(name, style: AppTextStyles.title),
            subtitle: Text(macAddress, style: AppTextStyles.bodySecondary),
            trailing: trailing,
            onTap: isConnecting || isConnected
                ? null
                : () {
                    context.read<BleScannerBloc>().add(BleDeviceSelected(device));
                  },
          ),
        );
      },
    );
  }
}
