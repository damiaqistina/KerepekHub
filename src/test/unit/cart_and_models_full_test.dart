import 'package:flutter_test/flutter_test.dart';
import 'package:kerepekhub/models/feedback_model.dart';
import 'package:kerepekhub/models/product.dart';
import 'package:kerepekhub/providers/cart_provider.dart';

void main() {
  group('Product.fromMap', () {
    test('parses product map with expected values', () {
      final product = Product.fromMap({
        'id': 'p10',
        'name': 'Kerepek Pisang Tanduk',
        'flavour': 'Salted',
        'size': 'Small',
        'price_myr': 12.5,
        'stock_count': 8,
        'image_url': 'assets/images/logo_kerepekhub.png',
      });

      expect(product.id, 'p10');
      expect(product.name, 'Kerepek Pisang Tanduk');
    });
  });

  group('Feedback models fromMap', () {
    test('parses DeliveredOrder.fromMap', () {
      final order = DeliveredOrder.fromMap({
        'order_id': 'ORD-2001',
        'cust_name': 'Damia',
        'date': '2026-12-23',
        'items_summary': ['Popia Simpul'],
        'total_myr': 18.0,
        'is_reviewed': false,
      });

      expect(order.orderID, 'ORD-2001');
      expect(order.isReviewed, isFalse);
    });

    test('parses CustomerReview.fromMap', () {
      final review = CustomerReview.fromMap({
        'id': 'rev-1',
        'cust_name': 'Damia',
        'order_id': 'ORD-2001',
        'date': '2026-12-23',
        'items_ordered': 'Popia Simpul',
        'rating': 5,
        'comment': 'Very crunchy',
      });

      expect(review.id, 'rev-1');
      expect(review.rating, 5);
    });
  });

  group('CartProvider full coverage', () {
    const snack = Product(
      id: 'p1',
      name: 'Popia Simpul',
      flavour: 'Original',
      size: 'Small',
      priceMyr: 10.0,
      stockCount: 2,
      imageUrl: '',
    );

    test(
      'handles Small and Large sizes, stock cap, removals, and clearCart',
      () {
        final cart = CartProvider();

        // Add Small twice (hits stockCount limit on 3rd try)
        expect(cart.addItem(snack, selectedSize: 'Small'), isTrue);
        expect(cart.addItem(snack, selectedSize: 'Small'), isTrue);
        expect(cart.addItem(snack, selectedSize: 'Small'), isFalse);

        // Add Large (triggers +4.00 unitPrice branch)
        expect(cart.addItem(snack, selectedSize: 'Large'), isTrue);

        expect(cart.totalProducts, 2);
        expect(cart.totalItemCount, 3);
        expect(cart.getQuantity('p1', selectedSize: 'Small'), 2);
        expect(cart.getQuantity('p1', selectedSize: 'Large'), 1);
        expect(cart.getQuantity('missing'), 0);
        expect(cart.items.length, 2);
        expect(cart.totalAmount, 34.0); // (10 * 2) + (14 * 1)

        // Decrement Small from 2 -> 1, then remove Large completely
        cart.removeOneItem('p1', selectedSize: 'Small');
        expect(cart.getQuantity('p1', selectedSize: 'Small'), 1);

        cart.removeOneItem('p1', selectedSize: 'Large');
        expect(cart.getQuantity('p1', selectedSize: 'Large'), 0);

        // Remove remaining Small via removeItem, then clearCart
        cart.removeItem('p1', selectedSize: 'Small');
        expect(cart.totalProducts, 0);

        cart.addItem(snack, selectedSize: 'Small');
        cart.clearCart();
        expect(cart.totalItemCount, 0);
        expect(cart.totalAmount, 0.0);
      },
    );
  });
}
