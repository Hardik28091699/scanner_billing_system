import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../screens/scanner/scanner_screen.dart';

class ScanFab extends StatelessWidget {
  const ScanFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.large(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScannerScreen()),
        );
      },
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 6,
      child: const Icon(Icons.qr_code_scanner, size: 36),
    );
  }
}
