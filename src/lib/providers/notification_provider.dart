import 'package:flutter/foundation.dart';

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String timestamp;
  final String targetRole; // 'owner' or 'customer'
  final String? orderId;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.targetRole,
    this.orderId,
    this.isRead = false,
  });
}

class NotificationProvider extends ChangeNotifier {
  final List<AppNotification> _notifications = [
    AppNotification(
      id: 'NTF-001',
      title: 'New Order Received',
      message: 'ORD-1045 placed by Ahmad Ali (RM18.00) via Doorstep Delivery.',
      timestamp: '18 Nov 2026, 01:20 pm',
      targetRole: 'owner',
      orderId: 'ORD-1045',
      isRead: false,
    ),
    AppNotification(
      id: 'NTF-002',
      title: 'Order Delivered',
      message: 'Your order ORD-1042 has been completed. Leave a review!',
      timestamp: '15 Nov 2026, 04:15 pm',
      targetRole: 'customer',
      orderId: 'ORD-1042',
      isRead: false,
    ),
  ];

  List<AppNotification> getForRole(String role) =>
      _notifications.where((n) => n.targetRole == role).toList();

  int unreadCountForRole(String role) =>
      _notifications.where((n) => n.targetRole == role && !n.isRead).length;

  void addNotification({
    required String title,
    required String message,
    required String targetRole,
    String? orderId,
  }) {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final amPm = now.hour >= 12 ? 'pm' : 'am';
    final ts =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}, $hour:${now.minute.toString().padLeft(2, '0')} $amPm';

    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${now.microsecondsSinceEpoch.toString().substring(8)}',
        title: title,
        message: message,
        timestamp: ts,
        targetRole: targetRole,
        orderId: orderId,
        isRead: false,
      ),
    );
    notifyListeners();
  }

  void markAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx].isRead = true;
      notifyListeners();
    }
  }

  void markAllAsRead(String role) {
    bool changed = false;
    for (final n in _notifications) {
      if (n.targetRole == role && !n.isRead) {
        n.isRead = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }
}