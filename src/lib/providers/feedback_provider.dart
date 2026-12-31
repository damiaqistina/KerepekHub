import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/feedback_model.dart';

class FeedbackProvider extends ChangeNotifier {
  SupabaseClient get _supabase => Supabase.instance.client;

  final List<DeliveredOrder> _orders = [];
  final List<CustomerReview> _reviews = [];
  final Set<String> _reviewedOrderIds = {};

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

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

  /// Loads all shop reviews and (for customers) their delivered/collected orders.
  Future<void> loadFeedbackData({bool isOwner = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Load all shop reviews
      final reviewRows = await _supabase
          .from('feedback')
          .select()
          .order('created_at', ascending: false);

      _reviews
        ..clear()
        ..addAll(reviewRows.map((row) => CustomerReview.fromMap(row)));

      _reviewedOrderIds
        ..clear()
        ..addAll(_reviews.map((r) => r.orderID));

      // 2. Load delivered/collected orders for the logged-in customer
      _orders.clear();
      if (!isOwner) {
        final user = _supabase.auth.currentUser;
        if (user != null) {
          final orderRows = await _supabase
              .from('orders')
              .select(
                'id, customer_name, order_status, total_amount, order_date, '
                'order_items(quantity, selected_size, products(name))',
              )
              .eq('user_id', user.id)
              .order('order_date', ascending: false);

          for (final row in orderRows) {
            final status = (row['order_status'] ?? '').toString().toLowerCase();
            final isDelivered =
                status.contains('deliver') || status.contains('collected');
            if (!isDelivered) continue;

            final orderId = row['id'].toString();
            final items = (row['order_items'] as List?) ?? [];
            final summary = items.map((item) {
              final prod = item['products'] as Map<String, dynamic>?;
              final name = prod?['name'] ?? 'Product';
              final size = item['selected_size'] ?? 'Small';
              final qty = item['quantity'] ?? 1;
              return '${qty}x $name ($size)';
            }).toList();

            final rawName = (row['customer_name'] ?? '').toString().trim();

            _orders.add(
              DeliveredOrder(
                orderID: orderId,
                custName: rawName.isEmpty ? 'Customer' : rawName,
                itemsSummary: summary,
                totalMyr: (row['total_amount'] as num?)?.toDouble() ?? 0.0,
                date: row['order_date']?.toString() ?? '',
                isReviewed: _reviewedOrderIds.contains(orderId),
              ),
            );
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Failed to load reviews: \$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Submits a new review to Supabase and refreshes the local state.
  Future<bool> submitReview({
    required DeliveredOrder order,
    required int rating,
    required String comment,
    bool isAnonymous = false,
    String? registeredCustomerName,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('Please log in before submitting feedback.');
      }

      final cleanComment = comment.trim().isEmpty
          ? 'Great service and delicious kerepek!'
          : comment.trim();

      String resolvedName = (registeredCustomerName ?? '').trim();
      if (!isAnonymous && resolvedName.isEmpty) {
        final profile = await _supabase
            .from('profiles')
            .select('first_name, last_name')
            .eq('id', user.id)
            .maybeSingle();
        resolvedName =
            '${profile?['first_name'] ?? ''}${profile?['last_name'] ?? ''}'
                .trim();
      }

      final displayName = isAnonymous
          ? 'Anonymous'
          : (resolvedName.isNotEmpty
              ? resolvedName
              : (order.custName.isNotEmpty && order.custName != 'Customer'
                  ? order.custName
                  : (user.email ?? 'Customer')));

      final inserted = await _supabase
          .from('feedback')
          .insert({
            'order_id': order.orderID,
            'user_id': user.id,
            'customer_name': displayName,
            'items_ordered': order.itemsSummary.join(', '),
            'rating': rating,
            'comment': cleanComment,
            'is_anonymous': isAnonymous,
          })
          .select()
          .single();

      _reviews.insert(0, CustomerReview.fromMap(inserted));
      _reviewedOrderIds.add(order.orderID);

      final idx = _orders.indexWhere((o) => o.orderID == order.orderID);
      if (idx != -1) {
        _orders[idx].isReviewed = true;
      }

      return true;
    } catch (e) {
      _errorMessage = 'Unable to submit review: \$e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}