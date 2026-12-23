import 'package:flutter/material.dart';
import '../models/feedback_model.dart';

class FeedbackProvider extends ChangeNotifier {
  final List<DeliveredOrder> _orders = [
    DeliveredOrder(
      orderID: 'ORD-1042',
      custName: 'Nic Co',
      itemsSummary: ['1x Crunchy Nestum Milk (Packet)'],
      totalMyr: 9.00,
      date: '15 Nov 2026',
      isReviewed: false,
    ),
    DeliveredOrder(
      orderID: 'ORD-1038',
      custName: 'Nic Co',
      itemsSummary: ['2x Seaweed Spicy Cheese (Packet)'],
      totalMyr: 19.00,
      date: '12 Nov 2026',
      isReviewed: false,
    ),
  ];

  final List<CustomerReview> _reviews = [
    const CustomerReview(
      id: 'REV-001',
      orderID: 'ORD-1020',
      custName: 'Anonymous',
      itemsOrdered: 'Crunchy Spicy Cheese (Packet)',
      rating: 5,
      comment:
          'Super crispy and generous spicy cheese coating! Will definitely reorder.',
      date: '06 Nov 2026',
    ),
    const CustomerReview(
      id: 'REV-002',
      orderID: 'ORD-1018',
      custName: 'Della',
      itemsOrdered: 'Seaweed Original (Packet)',
      rating: 4,
      comment: 'Fresh packaging and fast self-collection pickup at Serooja.',
      date: '31 Oct 2026',
    ),
  ];

  final Set<String> _reviewedOrderIds = {};

  List<DeliveredOrder> get eligibleOrders => _orders
      .where((o) => !o.isReviewed && !_reviewedOrderIds.contains(o.orderID))
      .toList();

  List<CustomerReview> get reviews => List.unmodifiable(_reviews);

  bool isOrderReviewed(String orderId) => _reviewedOrderIds.contains(orderId);

  double get averageRating {
    if (_reviews.isEmpty) return 0.0;
    final total = _reviews.fold(0, (sum, r) => sum + r.rating);
    return total / _reviews.length;
  }

  void submitReview({
    required DeliveredOrder order,
    required int rating,
    required String comment,
    bool isAnonymous = false,
    String? registeredCustomerName,
  }) {
    final cleanComment = comment.trim().isEmpty
        ? 'Great service and delicious kerepek!'
        : comment.trim();

    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final formattedDate =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';

    final displayName = isAnonymous
        ? 'Anonymous'
        : ((registeredCustomerName != null &&
                registeredCustomerName.trim().isNotEmpty)
            ? registeredCustomerName.trim()
            : order.custName);

    _reviews.insert(
      0,
      CustomerReview(
        id: 'REV-${(_reviews.length + 1).toString().padLeft(3, '0')}',
        orderID: order.orderID,
        custName: displayName,
        itemsOrdered: order.itemsSummary.join(', '),
        rating: rating,
        comment: cleanComment,
        date: formattedDate,
      ),
    );

    _reviewedOrderIds.add(order.orderID);

    final idx = _orders.indexWhere((o) => o.orderID == order.orderID);
    if (idx != -1) {
      _orders[idx].isReviewed = true;
    }

    notifyListeners();
  }
}