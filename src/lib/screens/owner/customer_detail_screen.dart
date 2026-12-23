import 'package:flutter/material.dart';
import '../../services/customer_service.dart';
import '../../widgets/kerepekhub_app_bar.dart';

class CustomerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late Future<List<Map<String, dynamic>>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = CustomerService().fetchOrders(widget.customer['id']);
  }

  String _date(String? iso) {
    if (iso == null) return '-';
    final d = DateTime.parse(iso).toLocal();
    return '${d.day}/${d.month}/${d.year}';
  }

  String _money(num? v) => 'RM ${(v ?? 0).toStringAsFixed(2)}';

  String _item(Map<String, dynamic> item) {
    final product = item['products'] as Map<String, dynamic>?;
    final name = product?['name'] ??
      product?['product_name'] ??
      product?['title'] ??
      'Product';
    final size = item['selected_size'] == null
      ? ''
      : ' (${item['selected_size']})';
    return '${item['quantity']} × $name$size, '
      '${_money(item['unit_price'])} each';
  }

  // The address used on the recent order
  String _latestAddress(List<Map<String, dynamic>> orders) {
    for (final o in orders) {
      final address = o['delivery_address'] as String?;
      if (address != null && address.trim().isNotEmpty) return address;
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    return Scaffold(
      appBar: const KerepekHubAppBar(
        screenName: 'Customer Details',
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _orders,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) debugPrint('ORDER ERROR: ${snap.error}');
          final orders = snap.data ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c['full_name'] ?? 'Unnamed',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text('Phone: ${c['phone'] ?? '-'}'),
                      Text('Delivery address: ${_latestAddress(orders)}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Order History',
                  style: Theme.of(context).textTheme.titleMedium),
              if (snap.hasError)
                const Text('Could not load order history')
              else if (orders.isEmpty)
                const Text('No order history'),
              for (final o in orders)
                Card(
                  child: ExpansionTile(
                    title: Text('${_date(o['order_date'])} · '
                        '${_money(o['total_amount'])}'),
                    subtitle: Text('Status: ${o['order_status'] ?? '-'}'),
                    childrenPadding: const EdgeInsets.all(16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order ID: ${o['id']}'),
                      Text('Method: ${o['delivery_method'] ?? '-'}'),
                      Text('Address: ${o['delivery_address'] ?? '-'}'),
                      const Divider(),
                      for (final item in (o['order_items'] as List? ?? []))
                        Text(_item(item)),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}