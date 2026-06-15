import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/product.dart';
import '../../../blocs/inventory/inventory_bloc.dart';
import '../../../blocs/inventory/inventory_event.dart';
import '../../../blocs/inventory/inventory_state.dart';
import '../../../data/remote/firestore_service.dart';

class InventoryTab extends StatefulWidget {
  const InventoryTab({super.key});

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _statusFilter = 'All'; // 'All', 'In Stock', 'Out of Stock'

  @override
  void initState() {
    super.initState();
    context.read<InventoryBloc>().add(LoadInventory());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddProductSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _AddInventoryItemSheet(
          onSaved: (product) {
            context.read<InventoryBloc>().add(AddInventoryItem(product));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${product.name} added to inventory!'),
                backgroundColor: AppColors.accent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        );
      },
    );
  }

  void _showEditStockDialog(BuildContext context, Product product) {
    final qtyCtrl = TextEditingController(text: product.stockQty.toString());
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text('Adjust Stock: ${product.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Update inventory stock levels for this store.',
                style: AppTextStyles.bodySecondary,
              ),
              const Gap(16),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                final newQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                context.read<InventoryBloc>().add(UpdateInventoryStock(product.id, newQty));
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Updated ${product.name} stock to $newQty!'),
                    backgroundColor: AppColors.primary,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('UPDATE'),
            ),
          ],
        );
      },
    );
  }

  void _showEditProductSheet(BuildContext context, Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _EditInventoryItemSheet(
          product: product,
          onSaved: (updatedProduct) {
            context.read<InventoryBloc>().add(UpdateInventoryProduct(updatedProduct));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${updatedProduct.name} updated successfully!'),
                backgroundColor: AppColors.accent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Search and status selector
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search products, brand, barcode...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  context.read<InventoryBloc>().add(const SearchInventory(''));
                                },
                              )
                            : null,
                      ),
                      onChanged: (val) {
                        context.read<InventoryBloc>().add(SearchInventory(val));
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Metrics summary card & Status Filter Chips
            BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoaded) {
                  return Column(
                    children: [
                      // Summary row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            _buildStatCard('Total Products', '${state.totalProducts}', AppColors.primary),
                            const Gap(12),
                            _buildStatCard('In Stock', '${state.inStockCount}', AppColors.accent),
                            const Gap(12),
                            _buildStatCard('Out of Stock', '${state.outOfStockCount}', AppColors.error),
                          ],
                        ),
                      ),
                      
                      // Filter chips row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            _buildFilterChip('All', state),
                            const Gap(8),
                            _buildFilterChip('In Stock', state),
                            const Gap(8),
                            _buildFilterChip('Out of Stock', state),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            const Divider(),

            // Product List
            Expanded(
              child: BlocBuilder<InventoryBloc, InventoryState>(
                builder: (context, state) {
                  if (state is InventoryLoading) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is InventoryFailure) {
                    return Center(
                      child: Text(
                        state.error,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    );
                  } else if (state is InventoryLoaded) {
                    // Client-side filtering based on status and search
                    var filtered = state.products;

                    // Apply Search Query
                    if (state.searchQuery.isNotEmpty) {
                      final query = state.searchQuery.toLowerCase();
                      filtered = filtered.where((p) {
                        return p.name.toLowerCase().contains(query) ||
                            (p.brand != null && p.brand!.toLowerCase().contains(query)) ||
                            p.barcode.contains(query);
                      }).toList();
                    }

                    // Apply Status Filter
                    if (_statusFilter == 'In Stock') {
                      filtered = filtered.where((p) => p.stockQty > 0).toList();
                    } else if (_statusFilter == 'Out of Stock') {
                      filtered = filtered.where((p) => p.stockQty <= 0).toList();
                    }

                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 50,
                                color: AppColors.textSecondary.withValues(alpha: 0.3),
                              ),
                              const Gap(12),
                              Text(
                                'No products found in this store\'s inventory.',
                                style: AppTextStyles.title.copyWith(color: AppColors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filtered.length,
                      padding: const EdgeInsets.only(bottom: 80),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        final isInStock = product.stockQty > 0;

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              product.name,
                                              style: AppTextStyles.title.copyWith(fontSize: 15),
                                            ),
                                          ),
                                          const Gap(8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isInStock
                                                  ? AppColors.accent.withValues(alpha: 0.1)
                                                  : AppColors.error.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              isInStock ? 'IN STOCK' : 'OUT OF STOCK',
                                              style: TextStyle(
                                                color: isInStock ? AppColors.accent : AppColors.error,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Gap(4),
                                      Row(
                                        children: [
                                          Text(
                                            product.brand ?? 'Generic',
                                            style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                                          ),
                                          const Gap(8),
                                          const Text('•'),
                                          const Gap(8),
                                          Text(
                                            'Barcode: ${product.barcode}',
                                            style: AppTextStyles.robotoCode.copyWith(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                      const Gap(8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            CurrencyFormatter.format(product.price),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.warehouse_outlined,
                                                size: 16,
                                                color: isInStock ? AppColors.textSecondary : AppColors.error,
                                              ),
                                              const Gap(6),
                                              Text(
                                                'Qty: ${product.stockQty}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: isInStock ? AppColors.textPrimary : AppColors.error,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const Gap(12),
                                IconButton(
                                  onPressed: () => _showEditProductSheet(context, product),
                                  icon: const Icon(Icons.edit, color: AppColors.primary),
                                  tooltip: 'Edit product details',
                                ),
                              ],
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
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddProductSheet(context),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('ADD PRODUCT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            ),
            const Gap(2),
            Text(
              title,
              style: AppTextStyles.bodySecondary.copyWith(fontSize: 10, color: color),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, InventoryState state) {
    final isSelected = _statusFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _statusFilter = label;
          });
        }
      },
    );
  }
}

class _AddInventoryItemSheet extends StatefulWidget {
  final Function(Product) onSaved;

  const _AddInventoryItemSheet({required this.onSaved});

  @override
  State<_AddInventoryItemSheet> createState() => _AddInventoryItemSheetState();
}

class _AddInventoryItemSheetState extends State<_AddInventoryItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '0');

  String _unit = 'pcs';
  double _gstRate = 18.0;
  String _category = 'General';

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
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final p = Product(
      id: const Uuid().v4(),
      barcode: _barcodeCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      price: double.parse(_priceCtrl.text.trim()),
      netWeight: double.tryParse(_weightCtrl.text.trim()),
      unit: _unit,
      brand: _brandCtrl.text.trim().isEmpty ? null : _brandCtrl.text.trim(),
      category: _category,
      gstRate: _gstRate,
      stockQty: int.tryParse(_stockCtrl.text.trim()) ?? 0,
      createdAt: now,
      updatedAt: now,
      storeId: FirestoreService().getActiveStoreId(),
    );

    widget.onSaved(p);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Add New Product', style: AppTextStyles.title.copyWith(fontSize: 18)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const Gap(10),

              // Barcode
              TextFormField(
                controller: _barcodeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Barcode *',
                  prefixIcon: Icon(Icons.qr_code_scanner),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Barcode is required';
                  return null;
                },
              ),
              const Gap(12),

              // Name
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

              // Brand & Category
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Brand',
                        prefixIcon: Icon(Icons.business),
                      ),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: const [
                        DropdownMenuItem(value: 'General', child: Text('General')),
                        DropdownMenuItem(value: 'Food', child: Text('Food')),
                        DropdownMenuItem(value: 'Hygiene', child: Text('Hygiene')),
                        DropdownMenuItem(value: 'Personal Care', child: Text('Personal Care')),
                        DropdownMenuItem(value: 'Confectionery', child: Text('Confectionery')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _category = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const Gap(12),

              // Weight & Unit
              Row(
                children: [
                  Expanded(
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
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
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

              // Price & GST
              Row(
                children: [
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
                  Expanded(
                    child: DropdownButtonFormField<double>(
                      value: _gstRate,
                      decoration: const InputDecoration(labelText: 'GST Rate'),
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

              // Stock Qty
              TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity *',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Stock quantity is required';
                  if (int.tryParse(val) == null) return 'Enter valid quantity';
                  return null;
                },
              ),
              const Gap(20),

              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'SAVE TO INVENTORY',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditInventoryItemSheet extends StatefulWidget {
  final Product product;
  final Function(Product) onSaved;

  const _EditInventoryItemSheet({required this.product, required this.onSaved});

  @override
  State<_EditInventoryItemSheet> createState() => _EditInventoryItemSheetState();
}

class _EditInventoryItemSheetState extends State<_EditInventoryItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;

  late String _unit;
  late double _gstRate;
  late String _category;

  @override
  void initState() {
    super.initState();
    _barcodeCtrl = TextEditingController(text: widget.product.barcode);
    _nameCtrl = TextEditingController(text: widget.product.name);
    _brandCtrl = TextEditingController(text: widget.product.brand ?? '');
    _weightCtrl = TextEditingController(text: widget.product.netWeight?.toString() ?? '');
    _priceCtrl = TextEditingController(text: widget.product.price.toString());
    _stockCtrl = TextEditingController(text: widget.product.stockQty.toString());
    _unit = widget.product.unit ?? 'pcs';
    _gstRate = widget.product.gstRate;
    _category = widget.product.category ?? 'General';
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
    if (!_formKey.currentState!.validate()) return;

    final p = widget.product.copyWith(
      barcode: _barcodeCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      price: double.parse(_priceCtrl.text.trim()),
      netWeight: double.tryParse(_weightCtrl.text.trim()),
      unit: _unit,
      brand: _brandCtrl.text.trim().isEmpty ? null : _brandCtrl.text.trim(),
      category: _category,
      gstRate: _gstRate,
      stockQty: int.tryParse(_stockCtrl.text.trim()) ?? 0,
      updatedAt: DateTime.now(),
    );

    widget.onSaved(p);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Edit Product Details', style: AppTextStyles.title.copyWith(fontSize: 18)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const Gap(10),

              // Barcode (Read-only)
              TextFormField(
                controller: _barcodeCtrl,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Barcode (Read-only)',
                  prefixIcon: Icon(Icons.qr_code_scanner),
                  filled: true,
                ),
              ),
              const Gap(12),

              // Name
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

              // Brand & Category
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Brand',
                        prefixIcon: Icon(Icons.business),
                      ),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: const [
                        DropdownMenuItem(value: 'General', child: Text('General')),
                        DropdownMenuItem(value: 'Food', child: Text('Food')),
                        DropdownMenuItem(value: 'Hygiene', child: Text('Hygiene')),
                        DropdownMenuItem(value: 'Personal Care', child: Text('Personal Care')),
                        DropdownMenuItem(value: 'Confectionery', child: Text('Confectionery')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _category = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const Gap(12),

              // Weight & Unit
              Row(
                children: [
                  Expanded(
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
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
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

              // Price & GST
              Row(
                children: [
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
                  Expanded(
                    child: DropdownButtonFormField<double>(
                      value: _gstRate,
                      decoration: const InputDecoration(labelText: 'GST Rate'),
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

              // Stock Qty
              TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity *',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Stock quantity is required';
                  if (int.tryParse(val) == null) return 'Enter valid quantity';
                  return null;
                },
              ),
              const Gap(20),

              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'UPDATE PRODUCT DETAILS',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
