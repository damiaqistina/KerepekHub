import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../providers/notification_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/kerepekhub_app_bar.dart';

class OrderProcessingScreen extends StatefulWidget {
  final int initialTabIndex;

  const OrderProcessingScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<OrderProcessingScreen> createState() =>
      _OrderProcessingScreenState();
}

class _OrderProcessingScreenState extends State<OrderProcessingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const Color _brandCharcoal = Color(0xFF222222);
  static const Color _brandYellow = Color(0xFFF4C430);

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshAll();
      }
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<OrderProvider>().loadOwnerOrders(),
      context.read<NotificationProvider>().loadNotifications(isOwner: true),
    ]);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Added Cancelled for both collection and delivery orders.
  List<String> _allowedNextStatuses(OrderRecord order) {
    final isCollection =
        order.deliveryMethod.toLowerCase().contains('collection');

    if (isCollection) {
      return [
        'Order taken',
        'Preparing',
        'Ready for collection',
        'Collected',
        'Cancelled',
      ];
    }

    return [
      'Order taken',
      'Preparing',
      'Out for delivery',
      'Delivered',
      'Cancelled',
    ];
  }

  Future<void> _updateStatus(
    OrderRecord order,
    String newStatus,
  ) async {
    if (!order.isPaymentVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment must be verified before updating status.',
          ),
          backgroundColor: Color(0xFFC62828),
        ),
      );
      return;
    }

    final ok = await context
        .read<OrderProvider>()
        .updateOrderStatus(order.orderId, newStatus);

    if (!mounted) return;

    if (ok) {
      await context.read<NotificationProvider>().addNotification(
        title: 'Order Status Updated',
        message: 'Your order ${order.displayOrderId} is now "$newStatus".',
        targetRole: 'customer',
        targetUserId: order.userId,
        orderId: order.orderId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${order.displayOrderId} updated to "$newStatus".',
          ),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to update order status. Please try again.',
          ),
          backgroundColor: Color(0xFFC62828),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final notifProvider = context.watch<NotificationProvider>();

    final activeOrders = orderProvider.getOrdersByTab('Active');
    final groupedDeliveries = orderProvider.groupedDeliveryOrders;
    final ownerNotifs = notifProvider.getForRole('owner');
    final unread = notifProvider.unreadCountForRole('owner');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KerepekHubAppBar(
        screenName: 'Order Processing',
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: _brandCharcoal,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh orders & alerts',
            icon: const Icon(Icons.refresh, color: _brandCharcoal),
            onPressed: _refreshAll,
          ),
          if (unread > 0)
            TextButton(
              onPressed: () => notifProvider.markAllAsRead('owner'),
              child: const Text('Mark all read'),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: _brandCharcoal,
          indicatorColor: _brandYellow,
          indicatorWeight: 3,
          tabs: [
            Tab(text: 'Incoming (${activeOrders.length})'),
            const Tab(text: 'Batches'),
            Tab(text: 'Alerts ($unread)'),
          ],
        ),
      ),
      body: orderProvider.isLoadingOrders
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : orderProvider.ordersError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          orderProvider.ordersError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _refreshAll,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildIncomingTab(activeOrders),
                    _buildDeliveryBatchesTab(groupedDeliveries),
                    _buildNotificationsTab(
                      ownerNotifs,
                      notifProvider,
                    ),
                  ],
                ),
    );
  }

  Widget _buildIncomingTab(List<OrderRecord> orders) {
    if (orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Center(
              child: Text(
                'There are currently no incoming orders.',
                style: TextStyle(
                  color: Color(0xFF777777),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          final statuses = _allowedNextStatuses(order);

          final selectedValue = statuses.contains(order.orderStatus)
              ? order.orderStatus
              : statuses.first;

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFFDDDDDD),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${order.displayOrderId} \u2022 ${order.customerName}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _brandCharcoal,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: order.isPaymentVerified
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.isPaymentVerified ? 'Paid' : 'Unverified',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: order.isPaymentVerified
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFC62828),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${order.deliveryMethod} \u2022 ${order.phoneNumber}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF555555),
                  ),
                ),
                Text(
                  order.address,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  order.items
                      .map(
                        (i) =>
                            '${i.quantity}x ${i.product.name} (${i.selectedSize})',
                      )
                      .join(', '),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _brandCharcoal,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'RM${order.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _brandCharcoal,
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(
                          '${order.orderId}_${order.deliveryMethod}_$selectedValue',
                        ),
                        initialValue: selectedValue,
                        isDense: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        items: statuses
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null && val != order.orderStatus) {
                            _updateStatus(order, val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDeliveryBatchesTab(
    Map<String, List<OrderRecord>> grouped,
  ) {
    if (grouped.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Center(
              child: Text(
                'No verified doorstep delivery batches available.',
                style: TextStyle(
                  color: Color(0xFF777777),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: grouped.entries.map((entry) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _brandYellow),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Batch: ${entry.key} (${entry.value.length} orders)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _brandCharcoal,
                  ),
                ),
                const SizedBox(height: 8),
                ...entry.value.map(
                  (o) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '\u2022 ${o.displayOrderId} - ${o.customerName} (${o.address})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNotificationsTab(
    List<AppNotification> notifs,
    NotificationProvider provider,
  ) {
    if (notifs.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Center(
              child: Text('No notifications yet.'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: notifs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final n = notifs[index];

          return InkWell(
            onTap: () => provider.markAsRead(n.id),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: n.isRead ? Colors.white : const Color(0xFFFFFBEA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: n.isRead ? const Color(0xFFEEEEEE) : _brandYellow,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!n.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE53935),
                            shape: BoxShape.circle,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          n.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      Text(
                        n.timestamp,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.message,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}