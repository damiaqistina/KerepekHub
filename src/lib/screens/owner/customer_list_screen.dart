import 'package:flutter/material.dart';
import '../../services/customer_service.dart';
import 'customer_detail_screen.dart';
import '../../widgets/kerepekhub_app_bar.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final _service = CustomerService();
  int _page = 0;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchCustomers(_page);
  }

  void _load(int page) {
    setState(() {
      _page = page;
      _future = _service.fetchCustomers(page);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const KerepekHubAppBar(
        screenName: 'Customers',
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            debugPrint('CUSTOMER ERROR: ${snap.error}');
            return Center(
              child: TextButton(
                onPressed: () => _load(_page),
                child: const Text('Could not load customers. Tap to retry.'),
              ),
            );
          }
          final rows = snap.data ?? [];
          final customers = rows.take(CustomerService.pageSize).toList();
          final hasNext = rows.length > CustomerService.pageSize;

          return Column(
            children: [
              Expanded(
                child: customers.isEmpty
                    ? const Center(child: Text('No customers found'))
                    : ListView.separated(
                        itemCount: customers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final c = customers[i];
                          return ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person)),
                            title: Text(c['full_name'] ?? 'Unnamed'),
                            subtitle: Text(c['phone'] ?? '-'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CustomerDetailScreen(customer: c),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _page > 0 ? () => _load(_page - 1) : null,
                      child: const Text('Previous'),
                    ),
                    Text('Page ${_page + 1}'),
                    TextButton(
                      onPressed: hasNext ? () => _load(_page + 1) : null,
                      child: const Text('Next'),
                    ),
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