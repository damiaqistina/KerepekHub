import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order_model.dart';
import '../models/product.dart';

class OrderProvider extends ChangeNotifier {
  SupabaseClient get _supabase => Supabase.instance.client;

  final List<OrderRecord> _orders = [];
  final List<OrderRecord> _customerOrders = [];

  bool _isLoadingOrders = false;
  bool _isLoadingCustomerOrders = false;

  String? _ordersError;
  String? _customerOrdersError;

  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingCustomerOrders => _isLoadingCustomerOrders;

  String? get ordersError => _ordersError;
  String? get customerOrdersError => _customerOrdersError;

  List<OrderRecord> get orders => List.unmodifiable(_orders);
  List<OrderRecord> get customerOrders => List.unmodifiable(_customerOrders);

  // ORDER CATEGORIES
  String _categoryForStatus(String status) {
    final value = status.trim().toLowerCase();

    if (value.contains('cancel')) {
      return 'Cancelled';
    }

    if (value == 'delivered' ||
        value == 'collected' ||
        value.contains('completed')) {
      return 'Completed';
    }

    return 'Active';
  }

  List<OrderRecord> getOrdersByTab(String categoryTab) {
    return _orders
        .where((order) => order.categoryTab == categoryTab)
        .toList();
  }

  List<OrderRecord> getCustomerOrdersByTab(String categoryTab) {
    return _customerOrders
        .where((order) => order.categoryTab == categoryTab)
        .toList();
  }

  // --------------------------------------------------
  // CONVERT SUPABASE ORDER INTO ORDER RECORD
  // --------------------------------------------------

  OrderRecord _mapOrder(Map<String, dynamic> row) {
    final status = (row['order_status'] ?? 'Order taken').toString();

    final rawItems = row['order_items'] as List<dynamic>? ?? [];
    final items = <OrderLineItem>[];

    for (final rawItem in rawItems) {
      final item = Map<String, dynamic>.from(rawItem);

      final rawProduct = item['products'];
      final productMap = rawProduct is Map
          ? Map<String, dynamic>.from(rawProduct)
          : <String, dynamic>{};

      final unitPrice = (item['unit_price'] as num?)?.toDouble() ?? 0.0;

      final selectedSize =
          (item['selected_size'] ?? productMap['size'] ?? 'Small').toString();

      final product = Product(
        id: (productMap['id'] ?? item['product_id'] ?? '').toString(),
        name: (productMap['name'] ?? 'Product unavailable').toString(),
        flavour: (productMap['flavour'] ?? '').toString(),
        size: (productMap['size'] ?? selectedSize).toString(),
        priceMyr: (productMap['price_myr'] as num?)?.toDouble() ?? unitPrice,
        stockCount: (productMap['stock_count'] as num?)?.toInt() ?? 0,
        imageUrl: (productMap['image_url'] ?? '').toString(),
        bestBefore: productMap['best_before'] == null
            ? null
            : DateTime.tryParse(productMap['best_before'].toString()),
      );

      items.add(
        OrderLineItem(
          product: product,
          quantity: (item['quantity'] as num?)?.toInt() ?? 1,
          selectedSize: selectedSize,
          purchasedUnitPrice: unitPrice,
        ),
      );
    }

    final rawDate = row['order_date']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(rawDate);

    final rawCustomerName = (row['customer_name'] ?? '').toString().trim();

    return OrderRecord(
      orderId: (row['id'] ?? '').toString(),
      userId: row['user_id']?.toString(),
      customerName: rawCustomerName.isEmpty ? 'Customer' : rawCustomerName,
      orderDate: parsedDate == null ? rawDate : _formatOrderDate(parsedDate),
      deliveryMethod: (row['delivery_method'] ?? '').toString(),
      address: (row['delivery_address'] ?? '').toString(),
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      orderStatus: status,
      isPaymentVerified:
          (row['payment_status'] ?? '').toString().trim().toLowerCase() ==
              'verified',
      categoryTab: _categoryForStatus(status),
      items: items,
      totalAmount: (row['total_amount'] as num?)?.toDouble(),
    );
  }

  String _formatOrderDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final day = date.day.toString().padLeft(2, '0');
    final month = months[date.month - 1];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'pm' : 'am';

    return '$day $month ${date.year}, '
        '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  // --------------------------------------------------
  // LOAD OWNER ORDERS
  // --------------------------------------------------

  Future<void> loadOwnerOrders() async {
    _isLoadingOrders = true;
    _ordersError = null;
    notifyListeners();

    try {
      final rows = await _supabase
          .from('orders')
          .select(
            'id, user_id, customer_name, order_date, delivery_method, '
            'delivery_address, latitude, longitude, order_status, '
            'payment_status, total_amount, '
            'order_items(quantity, unit_price, selected_size, products(*))',
          )
          .order('order_date', ascending: false);

      final loadedOrders = rows
          .map((row) => _mapOrder(Map<String, dynamic>.from(row)))
          .toList();

      _orders
        ..clear()
        ..addAll(loadedOrders);
    } catch (error) {
      _ordersError = 'Unable to load orders. $error';
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // LOAD SIGNED-IN CUSTOMER ORDERS
  // --------------------------------------------------

  Future<void> loadCustomerOrders() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      _customerOrders.clear();
      _customerOrdersError = 'Please sign in to view your order history.';
      _isLoadingCustomerOrders = false;
      notifyListeners();
      return;
    }

    _isLoadingCustomerOrders = true;
    _customerOrdersError = null;
    notifyListeners();

    try {
      final rows = await _supabase
          .from('orders')
          .select(
            'id, user_id, customer_name, order_date, delivery_method, '
            'delivery_address, latitude, longitude, order_status, '
            'payment_status, total_amount, '
            'order_items(quantity, unit_price, selected_size, products(*))',
          )
          .eq('user_id', user.id)
          .order('order_date', ascending: false);

      final loadedOrders = rows
          .map((row) => _mapOrder(Map<String, dynamic>.from(row)))
          .toList();

      _customerOrders
        ..clear()
        ..addAll(loadedOrders);
    } catch (error) {
      _customerOrdersError = 'Unable to load order history. $error';
    } finally {
      _isLoadingCustomerOrders = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // DELIVERY BATCHES
  // --------------------------------------------------

  Map<String, List<OrderRecord>> get groupedDeliveryOrders {
    final Map<String, List<OrderRecord>> grouped = {};

    for (final order in _orders) {
      final isDelivery = order.deliveryMethod.toLowerCase().contains('delivery');

      if (isDelivery &&
          order.isPaymentVerified &&
          order.categoryTab == 'Active' &&
          order.address.trim().isNotEmpty) {
        final dateKey =
            order.scheduledDate.isEmpty ? 'Unscheduled' : order.scheduledDate;

        final areaKey =
            order.deliveryArea.isEmpty ? 'General' : order.deliveryArea;

        final key = '$dateKey - $areaKey';

        grouped.putIfAbsent(key, () => []).add(order);
      }
    }

    return grouped;
  }

  // --------------------------------------------------
  // ADD NEW CHECKOUT ORDER
  // --------------------------------------------------

  void addOrder(OrderRecord newOrder) {
    _orders.insert(0, newOrder);
    _customerOrders.insert(0, newOrder);
    notifyListeners();
  }

  // --------------------------------------------------
  // UPDATE ORDER STATUS IN SUPABASE
  // --------------------------------------------------

  Future<bool> updateOrderStatus(
    String orderId,
    String newStatus,
  ) async {
    final index = _orders.indexWhere((order) => order.orderId == orderId);

    if (index == -1) {
      _ordersError = 'Order not found. Please refresh the order list.';
      notifyListeners();
      return false;
    }

    final old = _orders[index];

    if (!old.isPaymentVerified &&
        newStatus != 'Pending' &&
        newStatus != 'Order taken') {
      _ordersError = 'Please verify payment before processing this order.';
      notifyListeners();
      return false;
    }

    try {
      final result = await _supabase
          .from('orders')
          .update({'order_status': newStatus})
          .eq('id', orderId)
          .eq('payment_status', 'Verified')
          .select('id')
          .maybeSingle();

      if (result == null) {
        throw Exception(
          'Order was not updated. Please refresh and check its payment status or database permissions.',
        );
      }

      final updatedOrder = OrderRecord(
        orderId: old.orderId,
        userId: old.userId,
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
        categoryTab: _categoryForStatus(newStatus),
        items: old.items,
        totalAmount: old.totalAmount,
      );

      _orders[index] = updatedOrder;

      final customerIndex = _customerOrders.indexWhere(
        (order) => order.orderId == orderId,
      );

      if (customerIndex != -1) {
        _customerOrders[customerIndex] = updatedOrder;
      }

      _ordersError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _ordersError = 'Unable to update order status. $error';
      notifyListeners();
      return false;
    }
  }
}