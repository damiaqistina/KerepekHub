import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/feedback_model.dart';
import 'package:kerepekhub/models/order_model.dart';
import 'package:kerepekhub/models/product.dart';
import 'package:kerepekhub/providers/cart_provider.dart';
import 'package:kerepekhub/providers/feedback_provider.dart';
import 'package:kerepekhub/providers/notification_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';

void main() {
  const popiaSmall = Product(
    id: 'p-popia',
    name: 'Popia Simpul',
    flavour: 'Original',
    size: 'Small',
    priceMyr: 10.0,
    stockCount: 3,
    imageUrl: 'assets/images/logo_kerepekhub.png',
  );

  const pisangLarge = Product(
    id: 'p-pisang',
    name: 'Kerepek Pisang Tanduk',
    flavour: 'Salted',
    size: 'Large',
    priceMyr: 15.0,
    stockCount: 2,
    imageUrl: '',
  );

  group('CartProvider M4 Edge Cases', () {
    test('TC-M4-01: starts empty with zero totals', () {
      final cart = CartProvider();
      expect(cart.totalProducts, 0);
      expect(cart.totalItemCount, 0);
      expect(cart.totalAmount, 0.0);
    });

    test('TC-M4-02: tracks Small and Large variants as separate entries', () {
      final cart = CartProvider();
      cart.addItem(popiaSmall, selectedSize: 'Small');
      cart.addItem(popiaSmall, selectedSize: 'Large');
      expect(cart.totalProducts, 2);
      expect(cart.totalItemCount, 2);
      expect(cart.getQuantity('p-popia', selectedSize: 'Small'), 1);
      expect(cart.getQuantity('p-popia', selectedSize: 'Large'), 1);
    });

    test('TC-M4-03: blocks adding beyond product stockCount', () {
      final cart = CartProvider();
      expect(cart.addItem(pisangLarge, selectedSize: 'Small'), isTrue);
      expect(cart.addItem(pisangLarge, selectedSize: 'Small'), isTrue);
      expect(cart.addItem(pisangLarge, selectedSize: 'Small'), isFalse);
      expect(cart.getQuantity('p-pisang', selectedSize: 'Small'), 2);
    });

    test('TC-M4-04: removes one item safely without going negative', () {
      final cart = CartProvider();
      cart.removeOneItem('missing-id', selectedSize: 'Small');
      expect(cart.totalItemCount, 0);
    });

    test('TC-M4-05: calculates combined total across different products', () {
      final cart = CartProvider();
      cart.addItem(popiaSmall, selectedSize: 'Small'); // 10.0
      cart.addItem(pisangLarge, selectedSize: 'Small'); // 15.0
      expect(cart.totalAmount, 25.0);
    });

    test('TC-M4-06: removeItem deletes only the targeted variant', () {
      final cart = CartProvider();
      cart.addItem(popiaSmall, selectedSize: 'Small');
      cart.addItem(popiaSmall, selectedSize: 'Large');
      cart.removeItem('p-popia', selectedSize: 'Small');
      expect(cart.getQuantity('p-popia', selectedSize: 'Small'), 0);
      expect(cart.getQuantity('p-popia', selectedSize: 'Large'), 1);
    });

    test('TC-M4-07: clearCart resets items, counts, and totalAmount', () {
      final cart = CartProvider();
      cart.addItem(popiaSmall, selectedSize: 'Small');
      cart.addItem(pisangLarge, selectedSize: 'Small');
      cart.clearCart();
      expect(cart.items, isEmpty);
      expect(cart.totalItemCount, 0);
      expect(cart.totalAmount, 0.0);
    });

    test('TC-M4-08: getQuantity returns 0 for unknown product ID', () {
      final cart = CartProvider();
      expect(cart.getQuantity('does-not-exist'), 0);
    });
  });

  group('OrderLineItem & OrderProvider M4 Tests', () {
    test('TC-M4-09: OrderLineItem uses product price when override is null', () {
      final item = OrderLineItem(product: popiaSmall, quantity: 3);
      expect(item.unitPrice, 10.0);
      expect(item.subtotal, 30.0);
    });

    test('TC-M4-10: OrderLineItem uses purchasedUnitPrice override', () {
      final item = OrderLineItem(
        product: popiaSmall,
        quantity: 2,
        purchasedUnitPrice: 14.0,
      );
      expect(item.unitPrice, 14.0);
      expect(item.subtotal, 28.0);
    });

    test('TC-M4-11: OrderRecord computes total across multiple line items', () {
      final record = OrderRecord(
        orderId: 'ORD-M4-01',
        orderDate: '02 Jan 2027, 10:00 am',
        deliveryMethod: 'Pickup',
        address: 'Bintulu',
        orderStatus: 'Order taken',
        categoryTab: 'Active',
        items: [
          OrderLineItem(product: popiaSmall, quantity: 2), // 20.0
          OrderLineItem(product: pisangLarge, quantity: 1), // 15.0
        ],
      );
      expect(record.total, 35.0);
    });

    test('TC-M4-12: addOrder inserts order and increases count', () {
      final provider = OrderProvider();
      final before = provider.orders.length;
      provider.addOrder(
        OrderRecord(
          orderId: 'ORD-M4-02',
          orderDate: '02 Jan 2027, 11:00 am',
          deliveryMethod: 'Delivery',
          address: 'Kuching',
          orderStatus: 'Preparing',
          categoryTab: 'Active',
          items: [],
        ),
      );
      expect(provider.orders.length, before + 1);
    });

    test('TC-M4-13: getOrdersByTab returns list for All and Active', () {
      final provider = OrderProvider();
      expect(provider.getOrdersByTab('All'), isA<List<OrderRecord>>());
      expect(provider.getOrdersByTab('Active'), isA<List<OrderRecord>>());
    });

    test('TC-M4-14: updateOrderStatus returns false for missing order ID', () async {
      final provider = OrderProvider();
      final ok = await provider.updateOrderStatus('MISSING-999', 'Delivered');
      expect(ok, isFalse);
    });
  });

  group('NotificationProvider M4 Tests', () {
    test('TC-M4-15: addNotification targets owner without polluting customer', () {
      final provider = NotificationProvider();
      final beforeCustomer = provider.getForRole('customer').length;
      final beforeOwner = provider.getForRole('owner').length;
      provider.addNotification(
        title: 'New Order',
        message: 'Customer placed ORD-M4-03',
        targetRole: 'owner',
      );
      expect(provider.getForRole('owner').length, beforeOwner + 1);
      expect(provider.getForRole('customer').length, beforeCustomer);
    });

    test('TC-M4-16: markAllAsRead clears unread count for owner only', () {
      final provider = NotificationProvider();
      provider.addNotification(
        title: 'Stock Alert',
        message: 'Low stock for Popia Simpul',
        targetRole: 'owner',
      );
      provider.markAllAsRead('owner');
      expect(provider.unreadCountForRole('owner'), 0);
    });

    test('TC-M4-17: markAsRead ignores unknown notification ID safely', () {
      final provider = NotificationProvider();
      expect(() => provider.markAsRead('invalid-notif-id'), returnsNormally);
    });
  });

  group('Feedback & Product Models M4 Tests', () {
    test('TC-M4-18: Product.fromMap handles integer and double prices', () {
      final p = Product.fromMap({
        'id': 'p-99',
        'name': 'Kerepek Bawang',
        'flavour': 'Garlic',
        'size': 'Small',
        'price_myr': 9,
        'stock_count': 4,
        'image_url': '',
      });
      expect(p.priceMyr, 9.0);
      expect(p.stockCount, 4);
    });

    test('TC-M4-19: DeliveredOrder.fromMap maps reviewed flag accurately', () {
      final order = DeliveredOrder.fromMap({
        'order_id': 'ORD-M4-04',
        'customer_name': 'Sng Nic Co',
        'date': '2027-01-02',
        'items_summary': ['Popia Simpul'],
        'total_myr': 20.0,
        'is_reviewed': true,
      });
      expect(order.isReviewed, isTrue);
      expect(order.custName, 'Sng Nic Co');
    });

    test('TC-M4-20: CustomerReview retains rating and comment fields', () {
      const review = CustomerReview(
        id: 'rev-m4-1',
        custName: 'Anonymous',
        orderID: 'ORD-M4-04',
        date: '2027-01-02',
        itemsOrdered: 'Popia Simpul',
        rating: 4,
        comment: 'Fresh and tasty',
      );
      expect(review.rating, 4);
      expect(review.comment, 'Fresh and tasty');
      expect(review.custName, 'Anonymous');
    });
  });
}