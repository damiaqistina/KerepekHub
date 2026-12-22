import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../models/product.dart';

class OrderProvider extends ChangeNotifier {
  final List<OrderRecord> _orders = [
    const OrderRecord(
      orderId: 'ORD-1045',
      customerName: 'Ahmad Ali',
      phoneNumber: '012-3456789',
      orderDate: '18 Nov 2026, 01:20 pm',
      scheduledDate: '19 Nov 2026',
      deliveryMethod: 'Doorstep Delivery',
      address: '18 Jalan Hillside, Kuching, Sarawak',
      deliveryArea: 'Kuching Central',
      orderStatus: 'Order taken',
      isPaymentVerified: true,
      categoryTab: 'Active',
      items: [
        OrderLineItem(
          product: Product(
            id: '1',
            name: 'Crunchy Spicy Cheese',
            flavour: 'Spicy Cheese',
            size: 'Packet',
            priceMyr: 9.00,
            stockCount: 20,
            imageUrl: 'assets/images/spicy_cheese.png',
          ),
          quantity: 1,
        ),
        OrderLineItem(
          product: Product(
            id: '3',
            name: 'Seaweed Original',
            flavour: 'Original Seaweed',
            size: 'Packet',
            priceMyr: 9.00,
            stockCount: 18,
            imageUrl: 'assets/images/seaweed_original.png',
          ),
          quantity: 1,
        ),
      ],
    ),
    const OrderRecord(
      orderId: 'ORD-1046',
      customerName: 'Siti Aisyah',
      phoneNumber: '019-8765432',
      orderDate: '18 Nov 2026, 02:10 pm',
      scheduledDate: '19 Nov 2026',
      deliveryMethod: 'Doorstep Delivery',
      address: '25 Jalan Hills, Kuching, Sarawak',
      deliveryArea: 'Kuching Central',
      orderStatus: 'Preparing',
      isPaymentVerified: true,
      categoryTab: 'Active',
      items: [
        OrderLineItem(
          product: Product(
            id: '2',
            name: 'Crunchy Nestum Milk',
            flavour: 'Nestum Milk',
            size: 'Packet',
            priceMyr: 9.00,
            stockCount: 15,
            imageUrl: 'assets/images/nestum_milk.png',
          ),
          quantity: 2,
        ),
      ],
    ),
    const OrderRecord(
      orderId: 'ORD-1042',
      customerName: 'Nic Co',
      phoneNumber: '011-22334455',
      orderDate: '15 Nov 2026, 04:15 pm',
      scheduledDate: '15 Nov 2026',
      deliveryMethod: 'Self-Collection',
      address: 'Serooja Pickup Point, Kuching',
      deliveryArea: 'Serooja Pickup',
      orderStatus: 'Delivered',
      isPaymentVerified: true,
      categoryTab: 'Completed',
      items: [
        OrderLineItem(
          product: Product(
            id: '2',
            name: 'Crunchy Nestum Milk',
            flavour: 'Nestum Milk',
            size: 'Packet',
            priceMyr: 9.00,
            stockCount: 15,
            imageUrl: 'assets/images/nestum_milk.png',
          ),
          quantity: 1,
        ),
      ],
    ),
  ];

  List<OrderRecord> get orders => List.unmodifiable(_orders);

  List<OrderRecord> getOrdersByTab(String categoryTab) {
    return _orders.where((o) => o.categoryTab == categoryTab).toList();
  }

  /// FR-SUS-01: Groups verified doorstep delivery orders sharing the same area & date
  Map<String, List<OrderRecord>> get groupedDeliveryOrders {
    final Map<String, List<OrderRecord>> grouped = {};
    for (final o in _orders) {
      final isDelivery = o.deliveryMethod.toLowerCase().contains('delivery');
      if (isDelivery &&
          o.isPaymentVerified &&
          o.categoryTab == 'Active' &&
          o.address.trim().isNotEmpty) {
        final dateKey = o.scheduledDate.isEmpty ? 'Unscheduled' : o.scheduledDate;
        final areaKey = o.deliveryArea.isEmpty ? 'General' : o.deliveryArea;
        final key = '$dateKey • $areaKey';
        grouped.putIfAbsent(key, () => []).add(o);
      }
    }
    return grouped;
  }

  void addOrder(OrderRecord newOrder) {
    _orders.insert(0, newOrder);
    notifyListeners();
  }

  /// BR-05: Update status in sequence after payment verification
  bool updateOrderStatus(String orderId, String newStatus) {
    final index = _orders.indexWhere((order) => order.orderId == orderId);
    if (index == -1) return false;
    final old = _orders[index];

    if (!old.isPaymentVerified && newStatus != 'Pending' && newStatus != 'Order taken') {
      return false;
    }

    final completed = newStatus.toLowerCase().contains('deliver') ||
        newStatus.toLowerCase().contains('collected');

    _orders[index] = OrderRecord(
      orderId: old.orderId,
      customerName: old.customerName,
      phoneNumber: old.phoneNumber,
      orderDate: old.orderDate,
      scheduledDate: old.scheduledDate,
      deliveryMethod: old.deliveryMethod,
      address: old.address,
      deliveryArea: old.deliveryArea,
      orderStatus: newStatus,
      isPaymentVerified: old.isPaymentVerified,
      latitude: old.latitude,
      longitude: old.longitude,
      categoryTab: completed ? 'Completed' : old.categoryTab,
      items: old.items,
    );
    notifyListeners();
    return true;
  }
}
