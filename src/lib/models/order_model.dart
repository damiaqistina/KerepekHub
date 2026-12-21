import 'product.dart';

class OrderLineItem {
  final Product product;
  final int quantity;
  final String selectedSize;
  final double? purchasedUnitPrice;

  const OrderLineItem({
    required this.product,
    required this.quantity,
    this.selectedSize = 'Small',
    this.purchasedUnitPrice,
  });

  double get unitPrice => purchasedUnitPrice ?? product.priceMyr;

  double get subtotal => unitPrice * quantity;
}

class OrderRecord {
  final String orderId;
  final String orderDate;
  final String deliveryMethod;
  final String address;
  final String orderStatus;
  final double? latitude;
  final double? longitude;
  final String categoryTab;
  final List<OrderLineItem> items;

  const OrderRecord({
    required this.orderId,
    required this.orderDate,
    required this.deliveryMethod,
    required this.address,
    required this.orderStatus,
    this.latitude,
    this.longitude,
    required this.categoryTab,
    required this.items,
  });

  double get total =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);
}
