class DeliveredOrder {
  final String orderID;
  final String custName;
  final List<String> itemsSummary;
  final double totalMyr;
  final String date;
  bool isReviewed;

  DeliveredOrder({
    required this.orderID,
    required this.custName,
    required this.itemsSummary,
    required this.totalMyr,
    required this.date,
    this.isReviewed = false,
  });

  factory DeliveredOrder.fromMap(Map<String, dynamic> map) {
    return DeliveredOrder(
      orderID: map['order_id'].toString(),
      custName: map['customer_name'] ?? 'Customer',
      itemsSummary: List<String>.from(map['items_summary'] ?? []),
      totalMyr: (map['total_myr'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] ?? '',
      isReviewed: map['is_reviewed'] ?? false,
    );
  }
}

class CustomerReview {
  final String id;
  final String orderID;
  final String custName;
  final String itemsOrdered;
  final int rating;
  final String comment;
  final String date;

  const CustomerReview({
    required this.id,
    required this.orderID,
    required this.custName,
    required this.itemsOrdered,
    required this.rating,
    required this.comment,
    required this.date,
  });

  factory CustomerReview.fromMap(Map<String, dynamic> map) {
    final bool isAnonymous = map['is_anonymous'] == true;
    final rawDate =
        map['created_at']?.toString() ?? map['date']?.toString() ?? '';

    return CustomerReview(
      id: map['id'].toString(),
      orderID: map['order_id'].toString(),
      custName: isAnonymous
          ? 'Anonymous'
          : (map['customer_name']?.toString().trim().isNotEmpty == true
              ? map['customer_name'].toString().trim()
              : 'Customer'),
      itemsOrdered: map['items_ordered']?.toString() ?? '',
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      comment: map['comment']?.toString() ?? '',
      date: _formatDate(rawDate),
    );
  }

  static String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${parsed.day.toString().padLeft(2, '0')} '
        '${months[parsed.month - 1]} ${parsed.year}';
  }
}