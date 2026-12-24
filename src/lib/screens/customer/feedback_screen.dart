import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/feedback_model.dart';
import '../../providers/feedback_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/kerepekhub_app_bar.dart';

class FeedbackScreen extends StatefulWidget {
  final String? initialOrderId;
  final bool isOwner;

  const FeedbackScreen({
    super.key,
    this.initialOrderId,
    this.isOwner = false,
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _selectedRating = 0;
  String? _selectedOrderId;
  bool _isAnonymous = false;
  String? _registeredName;
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context
          .read<FeedbackProvider>()
          .loadFeedbackData(isOwner: widget.isOwner);
      if (!widget.isOwner) {
        _loadRegisteredCustomerName();
      }
    });
  }

  Future<void> _loadRegisteredCustomerName() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('first_name, last_name')
          .eq('id', user.id)
          .maybeSingle();
      final fullName =
          '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'
              .trim();
      if (!mounted) return;
      setState(() {
        _registeredName = fullName.isNotEmpty ? fullName : user.email;
      });
    } catch (_) {
      // Fall back to order customer name if profile lookup fails
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  List<DeliveredOrder> _getEligibleOrders(
    FeedbackProvider feedbackProvider,
    OrderProvider orderProvider,
  ) {
    final fromSupabase = feedbackProvider.eligibleOrders;
    final seenIds = fromSupabase.map((e) => e.orderID).toSet();

    final deliveredFromOrders = orderProvider.orders
        .where((o) =>
            o.orderStatus.toLowerCase().contains('deliver') ||
            o.orderStatus.toLowerCase().contains('collected'))
        .where((o) => !feedbackProvider.isOrderReviewed(o.orderId))
        .where((o) => !seenIds.contains(o.orderId))
        .where((o) {
          if (_registeredName == null || _registeredName!.isEmpty) return true;
          return o.customerName.toLowerCase() ==
              _registeredName!.toLowerCase();
        })
        .map(
          (o) => DeliveredOrder(
            orderID: o.orderId,
            custName: _registeredName ?? o.customerName,
            itemsSummary: o.items
                .map((i) =>
                    '${i.quantity}x ${i.product.name} (${i.selectedSize})')
                .toList(),
            totalMyr: o.total,
            date: o.orderDate,
            isReviewed: false,
          ),
        )
        .toList();

    return [...fromSupabase, ...deliveredFromOrders];
  }

  Future<void> _handleSubmit(
    FeedbackProvider provider,
    DeliveredOrder targetOrder,
  ) async {
    if (_selectedRating < 1 || _selectedRating > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a star rating (1-5) before submitting.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_commentController.text.trim().length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review comment cannot exceed 500 characters.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final ok = await provider.submitReview(
      order: targetOrder,
      rating: _selectedRating,
      comment: _commentController.text,
      isAnonymous: _isAnonymous,
      registeredCustomerName: _registeredName,
    );

    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Failed to submit review. Please try again.',
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
      return;
    }

    setState(() {
      _selectedOrderId = null;
      _selectedRating = 0;
      _commentController.clear();
      _isAnonymous = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Thank you! Your review has been submitted.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildRatingBadge(
    FeedbackProvider feedbackProvider,
    int reviewCount,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Color(0xFFF4C430), size: 16),
          const SizedBox(width: 4),
          Text(
            '${feedbackProvider.averageRating.toStringAsFixed(1)} ($reviewCount)',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF222222),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feedbackProvider = context.watch<FeedbackProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final eligibleOrders = _getEligibleOrders(feedbackProvider, orderProvider);
    final reviews = feedbackProvider.reviews;
    final hasEligible = eligibleOrders.isNotEmpty;

    if (!widget.isOwner &&
        hasEligible &&
        (_selectedOrderId == null ||
            !eligibleOrders.any((o) => o.orderID == _selectedOrderId))) {
      if (widget.initialOrderId != null &&
          eligibleOrders.any((o) => o.orderID == widget.initialOrderId)) {
        _selectedOrderId = widget.initialOrderId;
      } else {
        _selectedOrderId = eligibleOrders.first.orderID;
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KerepekHubAppBar(
        screenName: 'Reviews',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF222222)),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh reviews',
            onPressed: feedbackProvider.isLoading
                ? null
                : () => feedbackProvider.loadFeedbackData(
                      isOwner: widget.isOwner,
                    ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: feedbackProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () =>
                  feedbackProvider.loadFeedbackData(isOwner: widget.isOwner),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (feedbackProvider.errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE53935)),
                        ),
                        child: Text(
                          feedbackProvider.errorMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFFC62828),
                          ),
                        ),
                      ),
                    ],

                    // Customer review submission form (hidden for Owner)
                    if (!widget.isOwner) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Rate your order',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF222222),
                            ),
                          ),
                          _buildRatingBadge(feedbackProvider, reviews.length),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCCCCCC)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!hasEligible)
                              const Text(
                                'All delivered orders have been reviewed. Thank you!',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2E9E5B),
                                ),
                              )
                            else ...[
                              const Text(
                                'Select delivered order',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF555555),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedOrderId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFCCCCCC),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Color(0xFF222222),
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                items: eligibleOrders.map((order) {
                                  return DropdownMenuItem<String>(
                                    value: order.orderID,
                                    child: Text(
                                      '${order.orderID} • ${order.itemsSummary.join(', ')}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF222222),
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedOrderId = val),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: List.generate(5, (index) {
                                final starValue = index + 1;
                                return IconButton(
                                  iconSize: 32,
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    starValue <= _selectedRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: starValue <= _selectedRating
                                        ? const Color(0xFFF4C430)
                                        : const Color(0xFF888888),
                                  ),
                                  onPressed: hasEligible
                                      ? () => setState(
                                            () => _selectedRating = starValue,
                                          )
                                      : null,
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (context) {
                                final int charCount =
                                    _commentController.text.trim().length;
                                final bool isOverLimit = charCount > 500;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    TextField(
                                      controller: _commentController,
                                      enabled: hasEligible,
                                      maxLines: 3,
                                      onChanged: (_) => setState(() {}),
                                      style: const TextStyle(fontSize: 13.5),
                                      decoration: InputDecoration(
                                        hintText:
                                            'Share your feedback for your order (optional)...',
                                        hintStyle: const TextStyle(
                                          color: Color(0xFF888888),
                                          fontSize: 13,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.all(12),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                            color: isOverLimit
                                                ? const Color(0xFFE53935)
                                                : const Color(0xFFCCCCCC),
                                            width: isOverLimit ? 1.4 : 1.0,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                            color: isOverLimit
                                                ? const Color(0xFFE53935)
                                                : const Color(0xFF222222),
                                            width: 1.4,
                                          ),
                                        ),
                                        disabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFEEEEEE),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$charCount/500',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isOverLimit
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        color: isOverLimit
                                            ? const Color(0xFFE53935)
                                            : const Color(0xFF777777),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: hasEligible
                                  ? () => setState(
                                        () => _isAnonymous = !_isAnonymous,
                                      )
                                  : null,
                              borderRadius: BorderRadius.circular(6),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 48,
                                    child: Checkbox(
                                      value: _isAnonymous,
                                      activeColor: const Color(0xFF222222),
                                      onChanged: hasEligible
                                          ? (val) => setState(
                                                () =>
                                                    _isAnonymous = val ?? false,
                                              )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Post anonymously',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: hasEligible
                                          ? const Color(0xFF333333)
                                          : const Color(0xFF999999),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF222222),
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      const Color(0xFFCCCCCC),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: hasEligible &&
                                        _selectedOrderId != null &&
                                        !feedbackProvider.isSubmitting
                                    ? () {
                                        final targetOrder =
                                            eligibleOrders.firstWhere(
                                          (o) => o.orderID == _selectedOrderId,
                                        );
                                        _handleSubmit(
                                          feedbackProvider,
                                          targetOrder,
                                        );
                                      }
                                    : null,
                                child: feedbackProvider.isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Submit Feedback',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    // Recent Shop Reviews header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Shop Reviews',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF222222),
                          ),
                        ),
                        if (widget.isOwner)
                          _buildRatingBadge(feedbackProvider, reviews.length),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (reviews.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No reviews yet. Be the first to review!',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF777777),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: reviews.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final rev = reviews[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFEEEEEE)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      rev.custName,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF222222),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star,
                                          color: Color(0xFFF4C430),
                                          size: 16,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${rev.rating}/5',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF222222),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (rev.itemsOrdered.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    rev.itemsOrdered,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF2E9E5B),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  rev.comment,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF333333),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  rev.date,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF888888),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}