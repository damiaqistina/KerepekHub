import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../screens/customer/notification_screen.dart';
import '../screens/owner/order_processing_screen.dart';

class FloatingNotificationButton extends StatefulWidget {
  final bool isOwner;

  const FloatingNotificationButton({super.key, this.isOwner = false});

  @override
  State<FloatingNotificationButton> createState() =>
      _FloatingNotificationButtonState();
}

class _FloatingNotificationButtonState
    extends State<FloatingNotificationButton> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context
          .read<NotificationProvider>()
          .loadNotifications(isOwner: widget.isOwner);
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.isOwner ? 'owner' : 'customer';
    final unreadCount =
        context.watch<NotificationProvider>().unreadCountForRole(role);

    return FloatingActionButton(
      heroTag: widget.isOwner ? 'owner_notif_fab' : 'customer_notif_fab',
      backgroundColor: const Color(0xFF222222),
      foregroundColor: Colors.white,
      tooltip: 'Notifications',
      onPressed: () {
        if (widget.isOwner) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const OrderProcessingScreen(initialTabIndex: 2),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CustomerNotificationsScreen(),
            ),
          );
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined, size: 26),
          if (unreadCount > 0)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}