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
  final String? userId;
  final String customerName;
  final String phoneNumber;
  final String orderDate;
  final String scheduledDate;
  final String deliveryMethod;
  final String address;
  final String deliveryArea;
  final String orderStatus;
  final bool isPaymentVerified;
  final double? latitude;
  final double? longitude;
  final String categoryTab;
  final List<OrderLineItem> items;
  final double? totalAmount;

  const OrderRecord({
    required this.orderId,
    this.userId,
    this.customerName = 'Customer',
    this.phoneNumber = '',
    required this.orderDate,
    this.scheduledDate = '',
    required this.deliveryMethod,
    required this.address,
    this.deliveryArea = 'General',
    required this.orderStatus,
    this.isPaymentVerified = false,
    this.latitude,
    this.longitude,
    required this.categoryTab,
    required this.items,
    this.totalAmount,
  });

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get deliveryFee =>
      deliveryMethod.toLowerCase().contains('delivery') ? 4.00 : 0.0;

  double get total => totalAmount ?? (subtotal + deliveryFee);

  String get displayOrderId {
    final clean = orderId.trim();
    if (clean.length >= 8) {
      return 'ORD-${clean.substring(0, 8).toUpperCase()}';
    }
    return 'ORD-${clean.toUpperCase()}';
  }
}