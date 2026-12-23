import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/product.dart';

class StockProductManagementScreen extends StatefulWidget {
  const StockProductManagementScreen({super.key});

  @override
  State<StockProductManagementScreen> createState() =>
      _StockProductManagementScreenState();
}

class _StockProductManagementScreenState
    extends State<StockProductManagementScreen> {
  final _client = Supabase.instance.client;

  List<Product> _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  static const int _lowStockThreshold = 5;
  static const Color _charcoal = Color(0xFF222222);
  static const Color _yellow = Color(0xFFF4C430);

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _client.from('products').select().order('name');

      if (!mounted) return;

      setState(() {
        _products = response.map((item) => Product.fromMap(item)).toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  int get _lowStockCount => _products
      .where((p) => p.stockCount > 0 && p.stockCount <= _lowStockThreshold)
      .length;

  int get _outOfStockCount => _products.where((p) => p.stockCount == 0).length;

  Future<void> _changeStock(Product product, int change) async {
    final newStock = product.stockCount + change;

    if (newStock < 0) return;

    try {
      final response = await _client
          .from('products')
          .update({'stock_count': newStock})
          .eq('id', product.id)
          .select();

      if (response.isEmpty) {
        throw Exception(
          'No product row was updated. Check the product ID and Supabase RLS policies.',
        );
      }

      await _fetchProducts();
      _showMessage('Stock updated successfully.');
    } catch (error) {
      _showMessage('Unable to update stock: $error', isError: true);
    }
  }

  Future<void> _showProductForm({Product? product}) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: product?.name ?? '');
    final flavourController = TextEditingController(
      text: product?.flavour ?? '',
    );
    final sizeController = TextEditingController(
      text: product?.size ?? 'Packet',
    );
    final priceController = TextEditingController(
      text: product?.priceMyr.toString() ?? '',
    );
    final stockController = TextEditingController(
      text: product?.stockCount.toString() ?? '0',
    );
    final imageController = TextEditingController(
      text: product?.imageUrl ?? '',
    );

    DateTime? selectedBestBefore = product?.bestBefore;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(product == null ? 'Add Product' : 'Edit Product'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _formField(nameController, 'Product name'),
                _formField(flavourController, 'Flavour'),
                _formField(sizeController, 'Size'),
                _formField(
                  priceController,
                  'Price (RM)',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final price = double.tryParse(value ?? '');
                    if (price == null || price < 0) {
                      return 'Enter a valid price';
                    }
                    return null;
                  },
                ),
                _formField(
                  stockController,
                  'Stock quantity',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final stock = int.tryParse(value ?? '');
                    if (stock == null || stock < 0) {
                      return 'Enter a valid quantity';
                    }
                    return null;
                  },
                ),
                _formField(imageController, 'Image path or URL'),
                const SizedBox(height: 4),
                StatefulBuilder(
                  builder: (context, setDialogState) {
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedBestBefore == null
                                ? 'Best-before date: Not set'
                                : 'Best-before: ${selectedBestBefore!.day.toString().padLeft(2, '0')}/${selectedBestBefore!.month.toString().padLeft(2, '0')}/${selectedBestBefore!.year}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedBestBefore ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                selectedBestBefore = picked;
                              });
                            }
                          },
                          child: const Text('Choose date'),
                        ),
                        if (selectedBestBefore != null)
                          IconButton(
                            tooltip: 'Clear date',
                            onPressed: () {
                              setDialogState(() {
                                selectedBestBefore = null;
                              });
                            },
                            icon: const Icon(Icons.clear),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _charcoal,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              Navigator.pop(dialogContext, {
                'name': nameController.text.trim(),
                'flavour': flavourController.text.trim(),
                'size': sizeController.text.trim(),
                'price_myr': double.parse(priceController.text.trim()),
                'stock_count': int.parse(stockController.text.trim()),
                'image_url': imageController.text.trim(),
                'best_before': selectedBestBefore
                    ?.toIso8601String()
                    .split('T')
                    .first,
              });
            },
            child: const Text('Save Product'),
          ),
        ],
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 300));

    nameController.dispose();
    flavourController.dispose();
    sizeController.dispose();
    priceController.dispose();
    stockController.dispose();
    imageController.dispose();

    if (result == null || !mounted) return;

    try {
      if (product == null) {
        await _client.from('products').insert(result);
        _showMessage('Product added successfully.');
      } else {
        await _client.from('products').update(result).eq('id', product.id);
        _showMessage('Product updated successfully.');
      }

      await _fetchProducts();
    } catch (error) {
      _showMessage('Unable to save product: $error', isError: true);
    }
  }

  Widget _formField(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator:
            validator ??
            (value) => value == null || value.trim().isEmpty
                ? 'This field is required'
                : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text('Delete "${product.name}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _client.from('products').delete().eq('id', product.id);

      _showMessage('Product deleted.');
      await _fetchProducts();
    } catch (error) {
      _showMessage('Unable to delete product: $error', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFC62828)
            : const Color(0xFF2E7D32),
      ),
    );
  }

  Widget _summaryCard(String title, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stockLabel(Product product) {
    if (product.stockCount == 0) {
      return const Text(
        'Out of Stock',
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    }

    if (product.stockCount <= _lowStockThreshold) {
      return const Text(
        'Low Stock',
        style: TextStyle(
          color: Colors.deepOrange,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    }

    return const Text(
      'In Stock',
      style: TextStyle(
        color: Colors.green,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }

  Widget _bestBeforeLabel(Product product) {
    final date = product.bestBefore;

    if (date == null) {
      return const Text(
        'Best-before: Not set',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      );
    }

    final today = DateTime.now();
    final expiryDate = DateTime(date.year, date.month, date.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    final daysRemaining = expiryDate.difference(todayDate).inDays;

    if (daysRemaining < 0) {
      return const Text(
        'Expired',
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    }

    if (daysRemaining <= 30) {
      return Text(
        'Expiring soon ($daysRemaining days left)',
        style: const TextStyle(
          color: Colors.deepOrange,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    }

    return Text(
      'Best-before: ${expiryDate.day.toString().padLeft(2, '0')}/${expiryDate.month.toString().padLeft(2, '0')}/${expiryDate.year}',
      style: const TextStyle(color: Colors.green, fontSize: 12),
    );
  }

  Widget _productCard(Product product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: product.imageUrl.startsWith('http')
                        ? Image.network(
                            product.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.fastfood_outlined,
                              size: 30,
                              color: _charcoal,
                            ),
                          )
                        : Image.asset(
                            product.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.fastfood_outlined,
                              size: 30,
                              color: _charcoal,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${product.flavour} | ${product.size}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'RM ${product.priceMyr.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit product',
                  onPressed: () => _showProductForm(product: product),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete product',
                  onPressed: () => _deleteProduct(product),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
            _bestBeforeLabel(product),
            const SizedBox(height: 8),
            const Divider(height: 22),
            Row(
              children: [
                const Text(
                  'Stock quantity',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  onPressed: product.stockCount > 0
                      ? () => _changeStock(product, -1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '${product.stockCount}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => _changeStock(product, 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const SizedBox(width: 8),
                _stockLabel(product),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _charcoal,
        elevation: 0,
        title: const Text(
          'Stock & Product Management',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh products',
            onPressed: _fetchProducts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _yellow,
        foregroundColor: _charcoal,
        onPressed: () => _showProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load products from Supabase.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _fetchProducts,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchProducts,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  Row(
                    children: [
                      _summaryCard(
                        'Total Products',
                        _products.length,
                        _charcoal,
                      ),
                      const SizedBox(width: 8),
                      _summaryCard(
                        'Low Stock',
                        _lowStockCount,
                        Colors.deepOrange,
                      ),
                      const SizedBox(width: 8),
                      _summaryCard(
                        'Out of Stock',
                        _outOfStockCount,
                        Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Product Inventory',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _charcoal,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_products.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No products found.')),
                    )
                  else
                    ..._products.map(_productCard),
                ],
              ),
            ),
    );
  }
}
