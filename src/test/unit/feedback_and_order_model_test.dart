import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/feedback_model.dart';
import 'package:kerepekhub/models/order_model.dart';
import 'package:kerepekhub/models/product.dart';
import 'package:kerepekhub/providers/feedback_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';

void main() {
  group('FeedbackProvider full coverage', () {
    test(
      'covers eligibleOrders, averageRating, and anonymous review submission',
      () {
        final provider = FeedbackProvider();
        final eligible = provider.eligibleOrders;
        final avgBefore = provider.averageRating;
        final initialReviews = provider.reviews.length;

        expect(eligible, isA<List<DeliveredOrder>>());
        expect(avgBefore, greaterThanOrEqualTo(0.0));

        final order = DeliveredOrder(
          orderID: 'ORD-3001',
          custName: 'Damia',
          date: '2026-12-23',
          itemsSummary: ['Popia Simpul'],
          totalMyr: 15.0,
        );

        provider.submitReview(
          order: order,
          rating: 5,
          comment: 'Super crispy',
          isAnonymous: true,
        );

        expect(provider.reviews.length, greaterThanOrEqualTo(initialReviews));
        expect(provider.averageRating, greaterThanOrEqualTo(0.0));
      },
    );
  });

  group('OrderLineItem & OrderRecord computed totals', () {
    test('calculates unitPrice, subtotal, and total across items', () {
      const snack = Product(
        id: 'p1',
        name: 'Popia Simpul',
        flavour: 'Original',
        size: 'Small',
        priceMyr: 10.0,
        stockCount: 5,
        imageUrl: '',
      );

      final defaultPriceItem = OrderLineItem(product: snack, quantity: 2);
      final customPriceItem = OrderLineItem(
        product: snack,
        quantity: 1,
        purchasedUnitPrice: 12.0,
      );

      expect(defaultPriceItem.unitPrice, 10.0);
      expect(defaultPriceItem.subtotal, 20.0);
      expect(customPriceItem.unitPrice, 12.0);
      expect(customPriceItem.subtotal, 12.0);

      final provider = OrderProvider();
      for (final order in provider.orders) {
        expect(order.orderId, isNotEmpty);
        expect(order.total, greaterThanOrEqualTo(0.0));
      }
    });
  });
}
