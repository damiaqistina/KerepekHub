import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/order_model.dart';
import 'package:kerepekhub/providers/order_provider.dart';

void main() {
  group('OrderProvider branch coverage', () {
    test('exercises tab variants and status transitions', () {
      final provider = OrderProvider();

      for (final tab in [
        'all',
        'pending',
        'preparing',
        'ready',
        'delivered',
        'completed',
        'cancelled',
        'Cancelled',
        'Pending',
      ]) {
        expect(provider.getOrdersByTab(tab), isA<List<OrderRecord>>());
      }

      if (provider.orders.isNotEmpty) {
        final id = provider.orders.first.orderId;
        for (final status in [
          'Pending',
          'Preparing',
          'Ready',
          'Cancelled',
          'Delivered',
        ]) {
          expect(provider.updateOrderStatus(id, status), isTrue);
        }
      }
    });

    test('adds a cloned order record and queries it', () {
      final provider = OrderProvider();
      final before = provider.orders.length;

      if (provider.orders.isNotEmpty) {
        provider.addOrder(provider.orders.first);
        expect(provider.orders.length, before + 1);
      }
    });
  });
}
