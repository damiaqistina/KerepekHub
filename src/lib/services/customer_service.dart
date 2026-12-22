import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerService {
  static const pageSize = 10;
  final _db = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchCustomers(int page) async {
    final from = page * pageSize;
    final rows = await _db
        .from('profiles')
        .select('id, first_name, last_name')
        .eq('role', 'customer')
        .order('first_name', ascending: true)
        .order('id', ascending: true)
        .range(from, from + pageSize);

    return rows
      .map((r) => <String, dynamic>{
              ...r,
              'full_name':
                  '${r['first_name'] ?? ''} ${r['last_name'] ?? ''}'.trim(),
            })
        .toList();
}

  Future<List<Map<String, dynamic>>> fetchOrders(String customerId) {
    return _db
        .from('orders')
        .select('*, order_items(*, products(*))')
        .eq('user_id', customerId)
        .order('order_date', ascending: false);
  }
}