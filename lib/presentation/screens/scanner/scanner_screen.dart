import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';
import 'package:gap/gap.dart';

import '../../../data/models/product.dart';
import '../../../domain/repositories/product_repository.dart';
import '../../../blocs/scanner/scanner_bloc.dart';
import '../../../blocs/scanner/scanner_event.dart';
import '../../../blocs/scanner/scanner_state.dart';
import '../../../blocs/cart/cart_bloc.dart';
import '../../../blocs/cart/cart_event.dart';
import '../../../blocs/inventory/inventory_bloc.dart';
import '../../../blocs/inventory/inventory_event.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _isSheetOpen = false;
  bool _isTorchOn = false;

  @override
  void initState() {
    super.initState();
    context.read<ScannerBloc>().add(ScannerStarted());
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _showManualEntrySheet(String barcode) {
    if (_isSheetOpen) return;
    
    final productRepo = context.read<ProductRepository>();
    final cartBloc = context.read<CartBloc>();
    final scannerBloc = context.read<ScannerBloc>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isSheetOpen = true;
    });

    _scannerController.stop();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ManualProductEntrySheet(
          barcode: barcode,
          onSaved: (product) {
            // Save product to database
            productRepo.saveProduct(product).then((_) {
              // Add to checkout cart
              cartBloc.add(CartItemAdded(product));
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Saved & added ${product.name}!'),
                  backgroundColor: AppColors.accent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            });
            Navigator.pop(sheetContext);
          },
          onClosed: () {
            Navigator.pop(sheetContext);
          },
        );
      },
    ).then((_) {
      setState(() {
        _isSheetOpen = false;
      });
      _scannerController.start();
      scannerBloc.add(ScannerStarted());
    });
  }

  void _showOutOfStockDialog(BuildContext context, Product product) {
    _scannerController.stop();
    final qtyCtrl = TextEditingController(text: '10');
    final cartBloc = context.read<CartBloc>();
    final inventoryBloc = context.read<InventoryBloc>();
    final scannerBloc = context.read<ScannerBloc>();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              Gap(8),
              Text('Out of Stock'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Product ${product.name} is currently out of stock.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Gap(12),
              const Text(
                'Would you like to restock this product or add it to the cart anyway?',
              ),
              const Gap(16),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Restock Quantity',
                  prefixIcon: Icon(Icons.add_shopping_cart),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _scannerController.start();
                scannerBloc.add(ScannerStarted());
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                // Add to cart anyway
                cartBloc.add(CartItemAdded(product));
                Navigator.pop(dialogCtx);
                _scannerController.start();
                scannerBloc.add(ScannerStarted());
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Added ${product.name} to cart (Out of Stock!)'),
                    backgroundColor: AppColors.warning,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('ADD ANYWAY'),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 10;
                // Update stock in inventory
                inventoryBloc.add(UpdateInventoryStock(product.id, qty));
                // Add to cart with restocked details
                cartBloc.add(CartItemAdded(product.copyWith(stockQty: qty)));
                
                Navigator.pop(dialogCtx);
                _scannerController.start();
                scannerBloc.add(ScannerStarted());
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Restocked & added ${product.name} to cart!'),
                    backgroundColor: AppColors.accent,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('RESTOCK & ADD'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Item Camera'),
        actions: [
          IconButton(
            icon: Icon(
              _isTorchOn ? Icons.flash_on : Icons.flash_off,
              color: _isTorchOn ? Colors.amber : null,
            ),
            onPressed: () async {
              await _scannerController.toggleTorch();
              setState(() {
                _isTorchOn = !_isTorchOn;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_android),
            onPressed: () => _scannerController.switchCamera(),
          ),
        ],
      ),
      body: BlocListener<ScannerBloc, ScannerState>(
        listener: (context, state) {
          if (state is ScannerProductFound) {
            context.read<CartBloc>().add(CartItemAdded(state.product));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Scanned: ${state.product.name}'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.accent,
                duration: const Duration(seconds: 1),
              ),
            );
            // Restart detection after successful scan
            Future.delayed(const Duration(milliseconds: 1500), () {
              if (mounted && !_isSheetOpen) {
                _scannerController.start();
              }
            });
          } else if (state is ScannerProductOutOfStock) {
            _showOutOfStockDialog(context, state.product);
          } else if (state is ScannerProductNotFound) {
            _showManualEntrySheet(state.barcode);
          } else if (state is ScannerError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Scan Error: ${state.message}'),
                backgroundColor: AppColors.error,
              ),
            );
            _scannerController.start();
          }
        },
        child: Stack(
          children: [
            // Camera scanner
            MobileScanner(
              controller: _scannerController,
              onDetect: (capture) {
                final barcodes = capture.barcodes;
                if (barcodes.isNotEmpty && !_isSheetOpen) {
                  final code = barcodes.first.rawValue;
                  if (code != null && code.isNotEmpty) {
                    context.read<ScannerBloc>().add(BarcodeDetected(code));
                  }
                }
              },
            ),

            // Semi-transparent overlay with scanning frame
            const ScannerOverlayWidget(),

            // Top Status / Scanning Loader Indicator
            Positioned(
              top: 24,
              left: 16,
              right: 16,
              child: BlocBuilder<ScannerBloc, ScannerState>(
                builder: (context, state) {
                  if (state is ScannerLoading) {
                    return Card(
                      color: AppColors.primary,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            const Gap(12),
                            Text(
                              'Looking up database...',
                              style: AppTextStyles.bodyPrimary.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Card(
                    color: Colors.black.withOpacity(0.6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      child: Text(
                        'Align barcode inside the bracket frame',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary.copyWith(color: Colors.white),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom Manual entry fallback button
            Positioned(
              bottom: 40,
              left: 32,
              right: 32,
              child: ElevatedButton.icon(
                onPressed: () {
                  _showManualEntrySheet('');
                },
                icon: const Icon(Icons.edit_note),
                label: const Text('Manually Enter Barcode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cardBg,
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ScannerOverlayWidget extends StatelessWidget {
  const ScannerOverlayWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Outer dark translucent boundary
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.55),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                color: Colors.black,
              ),
              Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Bright corner brackets
        Center(
          child: SizedBox(
            width: 250,
            height: 250,
            child: CustomPaint(
              painter: FrameCornerPainter(),
            ),
          ),
        ),
      ],
    );
  }
}

class FrameCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const cornerLength = 25.0;
    const radius = 16.0;

    final path = Path();
    
    // Top Left Corner
    path.moveTo(0, cornerLength);
    path.lineTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);
    path.lineTo(cornerLength, 0);

    // Top Right Corner
    path.moveTo(size.width - cornerLength, 0);
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    path.lineTo(size.width, cornerLength);

    // Bottom Right Corner
    path.moveTo(size.width, size.height - cornerLength);
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(size.width, size.height, size.width - radius, size.height);
    path.lineTo(size.width - cornerLength, size.height);

    // Bottom Left Corner
    path.moveTo(cornerLength, size.height);
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);
    path.lineTo(0, size.height - cornerLength);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ManualProductEntrySheet extends StatefulWidget {
  final String barcode;
  final Function(Product) onSaved;
  final VoidCallback onClosed;

  const ManualProductEntrySheet({
    super.key,
    required this.barcode,
    required this.onSaved,
    required this.onClosed,
  });

  @override
  State<ManualProductEntrySheet> createState() => _ManualProductEntrySheetState();
}

class _ManualProductEntrySheetState extends State<ManualProductEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  
  late final TextEditingController _barcodeCtrl;
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '100');

  String _unit = 'pcs';
  double _gstRate = 18.0;

  @override
  void initState() {
    super.initState();
    _barcodeCtrl = TextEditingController(text: widget.barcode);
  }

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _weightCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();
      final product = Product(
        id: const Uuid().v4(),
        barcode: _barcodeCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        price: double.parse(_priceCtrl.text.trim()),
        netWeight: double.tryParse(_weightCtrl.text.trim()),
        unit: _unit,
        brand: _brandCtrl.text.trim().isNotEmpty ? _brandCtrl.text.trim() : null,
        gstRate: _gstRate,
        stockQty: int.tryParse(_stockCtrl.text.trim()) ?? 100,
        createdAt: now,
        updatedAt: now,
      );

      widget.onSaved(product);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('New Product to Inventory', style: AppTextStyles.h2),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: widget.onClosed,
                  ),
                ],
              ),
              const Divider(),
              const Gap(10),
              
              // Barcode field
              TextFormField(
                controller: _barcodeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Barcode Number *',
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Barcode is required';
                  return null;
                },
              ),
              const Gap(12),

              // Name field
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Product Name *',
                  prefixIcon: Icon(Icons.shopping_bag_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Product name is required';
                  return null;
                },
              ),
              const Gap(12),

              // Brand field
              TextFormField(
                controller: _brandCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Brand / Manufacturer (Optional)',
                  prefixIcon: Icon(Icons.business),
                ),
              ),
              const Gap(12),

              Row(
                children: [
                  // Weight
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Net Weight',
                        prefixIcon: Icon(Icons.scale),
                      ),
                    ),
                  ),
                  const Gap(12),
                  // Unit
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'pcs', child: Text('pcs')),
                        DropdownMenuItem(value: 'g', child: Text('grams (g)')),
                        DropdownMenuItem(value: 'ml', child: Text('ml')),
                        DropdownMenuItem(value: 'kg', child: Text('kg')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _unit = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const Gap(12),

              Row(
                children: [
                  // Price
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Sale Price (INR) *',
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Price is required';
                        if (double.tryParse(val.trim()) == null) return 'Enter valid price';
                        return null;
                      },
                    ),
                  ),
                  const Gap(12),
                  // GST
                  Expanded(
                    child: DropdownButtonFormField<double>(
                      value: _gstRate,
                      decoration: const InputDecoration(
                        labelText: 'GST Rate',
                      ),
                      items: const [
                        DropdownMenuItem(value: 0.0, child: Text('0%')),
                        DropdownMenuItem(value: 5.0, child: Text('5%')),
                        DropdownMenuItem(value: 12.0, child: Text('12%')),
                        DropdownMenuItem(value: 18.0, child: Text('18%')),
                        DropdownMenuItem(value: 28.0, child: Text('28%')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _gstRate = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const Gap(12),

              // Stock
              TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (val) {
                  if (val != null && val.isNotEmpty && int.tryParse(val) == null) {
                    return 'Enter valid quantity';
                  }
                  return null;
                },
              ),
              const Gap(24),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Save Product & Add to Cart'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
