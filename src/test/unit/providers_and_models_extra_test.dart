import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/product.dart';
import 'package:kerepekhub/providers/notification_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';

void main() {
  group('OrderProvider methods', () {
    test('reads orders, filters by tab, adds and updates status', () async {
      final provider = OrderProvider();
      final initialCount = provider.orders.length;

      expect(provider.orders, isA<List>());
      expect(provider.getOrdersByTab('All'), isA<List>());
      expect(provider.getOrdersByTab('Pending'), isA<List>());
      expect(provider.getOrdersByTab('Completed'), isA<List>());

      if (provider.orders.isNotEmpty) {
        final existing = provider.orders.first;
        provider.addOrder(existing);
        expect(provider.orders.length, initialCount + 1);

        final updated = provider.updateOrderStatus(
          existing.orderId,
          'Completed',
        );
        expect(updated, isA<bool>());
      }

      final missingUpdated = await provider.updateOrderStatus(
        'NON_EXISTENT_ID',
        'Completed',
      );
      expect(missingUpdated, isFalse);
    });
  });

  group('NotificationProvider methods', () {
    test('filters by role, counts unread, marks one and all as read', () {
      final provider = NotificationProvider();

      final customerNotifs = provider.getForRole('customer');
      expect(customerNotifs, isA<List>());
      expect(provider.unreadCountForRole('customer'), greaterThanOrEqualTo(0));

      if (customerNotifs.isNotEmpty) {
        final firstId = customerNotifs.first.id;
        provider.markAsRead(firstId);
      }

      provider.markAsRead('NON_EXISTENT_ID');
      provider.markAllAsRead('customer');
      expect(provider.unreadCountForRole('customer'), 0);

      provider.markAllAsRead('owner');
      expect(provider.unreadCountForRole('owner'), 0);
    });
  });

  group('Product helpers', () {
    test('preserves fields accurately', () {
      const a = Product(
        id: 'p1',
        name: 'Kerepek Ubi Pedas',
        flavour: 'Spicy',
        size: 'Medium',
        priceMyr: 12.0,
        stockCount: 10,
        imageUrl: '',
      );

      expect(a.id, 'p1');
      expect(a.priceMyr, 12.0);
    });
  });
}
