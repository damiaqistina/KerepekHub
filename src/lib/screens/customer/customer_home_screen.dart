import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/floating_notification_button.dart';
import '../owner/authentication.dart';
import 'catalog_screen.dart';
import 'feedback_screen.dart';
import 'order_history_screen.dart';
import 'order_tracking_screen.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    context.read<PaymentProvider>().setOwnerLogin(false);
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }

  Future<void> _openOrderTracking(BuildContext context) async {
    final orderProvider = context.read<OrderProvider>();
    await orderProvider.loadCustomerOrders();

    if (!context.mounted) return;

    final activeOrders = orderProvider.getCustomerOrdersByTab('Active');

    if (activeOrders.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('You have no active orders to track.'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    if (activeOrders.length == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(order: activeOrders.first),
        ),
      );
      return;
    }

    // Multiple active orders: let the customer pick which one to track.
    final selectedOrder = await showModalBottomSheet<OrderRecord>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Select Order to Track',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF222222),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: activeOrders.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final order = activeOrders[index];
                  return ListTile(
                    title: Text(
                      order.displayOrderId,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${order.orderStatus} • ${order.orderDate}',
                    ),
                    trailing: Text(
                      'RM${order.total.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () => Navigator.pop(sheetContext, order),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || selectedOrder == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(order: selectedOrder),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Logout',
          icon: const Icon(Icons.logout, color: Color(0xFF222222)),
          onPressed: () => _handleLogout(context),
        ),
        title: Image.asset(
          'assets/images/kerepekhub_logo_font.png',
          height: 26,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Text(
            'KerepekHub',
            style: TextStyle(
              color: Color(0xFF222222),
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFEEEEEE), height: 1),
        ),
      ),
      floatingActionButton: const FloatingNotificationButton(isOwner: false),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    Expanded(
                      child: _BannerRowTile(
                        label: 'MENU',
                        imageAsset: 'assets/images/spicy_cheese.png',
                        overlayColor: const Color(0x99097706),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CatalogScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _BannerRowTile(
                        label: 'ORDER TRACKING',
                        imageAsset: 'assets/images/seaweed_spicy.png',
                        overlayColor: const Color(0x990F766E),
                        onTap: () => _openOrderTracking(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _BannerRowTile(
                        label: 'ORDER HISTORY',
                        imageAsset: 'assets/images/seaweed_original.png',
                        overlayColor: const Color(0x991F2937),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrderHistoryScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _BannerRowTile(
                        label: 'REVIEWS',
                        imageAsset: 'assets/images/nestum_milk.png',
                        overlayColor: const Color(0x993730A3),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FeedbackScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                '• Crisp delicacy brought to you by Serooja •',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF222222),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerRowTile extends StatelessWidget {
  final String label;
  final String imageAsset;
  final Color overlayColor;
  final VoidCallback onTap;

  const _BannerRowTile({
    required this.label,
    required this.imageAsset,
    required this.overlayColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: overlayColor,
      borderRadius: BorderRadius.circular(4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Container(color: overlayColor),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}