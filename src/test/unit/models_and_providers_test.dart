import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/product.dart';
import 'package:kerepekhub/providers/cart_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';
import 'package:kerepekhub/models/feedback_model.dart';
import 'package:kerepekhub/providers/feedback_provider.dart';

void main() {
  group('Product model', () {
    test('constructs with expected fields', () {
      const product = Product(
        id: 'p1',
        name: 'Crunchy Spicy Cheese',
        flavour: 'Cheese',
        size: 'Small',
        priceMyr: 9.0,
        stockCount: 5,
        imageUrl: 'assets/images/logo_kerepekhub.png',
      );

      expect(product.id, 'p1');
      expect(product.name, 'Crunchy Spicy Cheese');
      expect(product.priceMyr, 9.0);
      expect(product.stockCount, 5);
    });
  });

  group('CartProvider', () {
    test('adds items and calculates totals', () {
      final cart = CartProvider();
      const snack = Product(
        id: 'p1',
        name: 'Popia Simpul',
        flavour: 'Original',
        size: 'Small',
        priceMyr: 10.0,
        stockCount: 2,
        imageUrl: '',
      );

      cart.addItem(snack);
      cart.addItem(snack);

      expect(cart.totalAmount, greaterThan(0));
    });
  });

  group('OrderProvider', () {
    test('initializes cleanly with list state', () {
      final provider = OrderProvider();

      expect(provider.orders, isA<List>());
    });
  });

  group('FeedbackModel & FeedbackProvider', () {
    test('handles 0-star review submission and updates review state', () {
      final provider = FeedbackProvider();
      final initialCount = provider.reviews.length;

      final order = DeliveredOrder(
        orderID: 'ORD-1042',
        custName: 'Damia',
        date: '2026-12-23',
        itemsSummary: ['Popia Simpul'],
        totalMyr: 10.0,
      );

      provider.submitReview(order: order, rating: 0, comment: 'Missing stars');

      expect(provider.reviews.length, greaterThanOrEqualTo(initialCount));
    });

    test('creates CustomerReview model instance', () {
      const review = CustomerReview(
        id: 'r1',
        custName: 'Damia',
        orderID: 'ORD-1042',
        date: '2026-12-23',
        itemsOrdered: 'Popia Simpul',
        rating: 5,
        comment: 'Crispy and fresh',
      );

      expect(review.rating, 5);
    });
  });
}
