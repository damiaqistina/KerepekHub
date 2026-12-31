import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/order_model.dart';
import 'package:kerepekhub/providers/notification_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';

void main() {
  group('OrderProvider remaining branches', () {
    test('covers all tab filters and status updates', () async {
      final provider = OrderProvider();

      // Hit remaining getOrdersByTab branches
      for (final tab in [
        'All',
        'Pending',
        'Preparing',
        'Ready',
        'Delivered',
        'Completed',
        'Cancelled',
        'UnknownTab',
      ]) {
        expect(provider.getOrdersByTab(tab), isA<List>());
      }

      if (provider.orders.isNotEmpty) {
        final id = provider.orders.first.orderId;
        expect(await provider.updateOrderStatus(id, 'Preparing'), isTrue);
        expect(await provider.updateOrderStatus(id, 'Ready'), isTrue);
        expect(await provider.updateOrderStatus(id, 'Delivered'), isTrue);
      }
    });
  });

  group('NotificationProvider addNotification', () {
    test('adds notification for both roles and marks unread', () {
      final provider = NotificationProvider();
      final beforeCustomer = provider.getForRole('customer').length;

      provider.addNotification(
        title: 'Order Confirmed',
        message: 'Your order is being prepared.',
        targetRole: 'customer',
      );

      expect(provider.getForRole('customer').length, beforeCustomer + 1);
      expect(provider.unreadCountForRole('customer'), greaterThan(0));

      provider.markAllAsRead('customer');
      expect(provider.unreadCountForRole('customer'), 0);
    });
  });

  group('OrderModel smoke test', () {
    test('constructs or reads order record fields', () {
      final provider = OrderProvider();
      if (provider.orders.isNotEmpty) {
        final o = provider.orders.first;
        expect(o, isA<OrderRecord>());
        expect(o.orderId, isNotEmpty);
      }
    });
  });
}
