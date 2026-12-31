import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String timestamp;
  final String targetRole; // 'owner' or 'customer'
  final String? targetUserId;
  final String? orderId;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.targetRole,
    this.targetUserId,
    this.orderId,
    this.isRead = false,
  });

  static String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final amPm = local.hour >= 12 ? 'pm' : 'am';
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}, $hour:${local.minute.toString().padLeft(2, '0')} $amPm';
  }

  factory AppNotification.fromMap(Map<String, dynamic> row) {
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.now();

    return AppNotification(
      id: row['id'].toString(),
      title: (row['title'] ?? '').toString(),
      message: (row['message'] ?? '').toString(),
      timestamp: _formatTimestamp(createdAt),
      targetRole: (row['target_role'] ?? 'customer').toString(),
      targetUserId: row['target_user_id']?.toString(),
      orderId: row['order_id']?.toString(),
      isRead: row['is_read'] == true,
    );
  }
}

class NotificationProvider extends ChangeNotifier {
  SupabaseClient? get _supabaseOrNull {
    try {
      return Supabase.instance.client;
    } on AssertionError {
      return null;
    } catch (_) {
      return null;
    }
  }

  final List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<AppNotification> getForRole(String role) =>
      _notifications.where((n) => n.targetRole == role).toList();

  int unreadCountForRole(String role) =>
      _notifications.where((n) => n.targetRole == role && !n.isRead).length;

  /// Loads notifications from Supabase for either 'owner' or 'customer'.
  Future<void> loadNotifications({required bool isOwner}) async {
    final supabase = _supabaseOrNull;
    if (supabase == null) return;

    final user = supabase.auth.currentUser;
    if (user == null) {
      _notifications.clear();
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final rows = isOwner
          ? await supabase
              .from('notifications')
              .select()
              .eq('target_role', 'owner')
              .order('created_at', ascending: false)
          : await supabase
              .from('notifications')
              .select()
              .eq('target_role', 'customer')
              .eq('target_user_id', user.id)
              .order('created_at', ascending: false);

      final loaded = rows
          .map((row) => AppNotification.fromMap(Map<String, dynamic>.from(row)))
          .toList();

      final role = isOwner ? 'owner' : 'customer';
      _notifications
        ..removeWhere((n) => n.targetRole == role)
        ..addAll(loaded);
    } catch (e) {
      debugPrint('Failed to load notifications: $e');
      _errorMessage = 'Failed to load notifications: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Inserts a notification into Supabase without chaining `.select()`
  /// so cross-role inserts (customer -> owner, owner -> customer) are not
  /// blocked by SELECT RLS policies.
  Future<bool> addNotification({
    required String title,
    required String message,
    required String targetRole,
    String? targetUserId,
    String? orderId,
  }) async {
    final supabase = _supabaseOrNull;

    // Fallback for unit tests running without Supabase initialized
    if (supabase == null) {
      _notifications.insert(
        0,
        AppNotification(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          message: message,
          timestamp: AppNotification._formatTimestamp(DateTime.now()),
          targetRole: targetRole,
          targetUserId: targetUserId,
          orderId: orderId,
          isRead: false,
        ),
      );
      notifyListeners();
      return true;
    }

    try {
      await supabase.from('notifications').insert({
        'title': title,
        'message': message,
        'target_role': targetRole,
        'target_user_id': targetUserId,
        'order_id': orderId,
      });

      final user = supabase.auth.currentUser;
      if (user != null) {
        if (targetRole == 'customer' && targetUserId == user.id) {
          await loadNotifications(isOwner: false);
        } else if (targetRole == 'owner' && targetUserId == null) {
          await loadNotifications(isOwner: true);
        }
      }
      return true;
    } catch (e) {
      debugPrint('Notification insert failed: $e');
      _errorMessage = 'Failed to send notification: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1 || _notifications[idx].isRead) return;

    final supabase = _supabaseOrNull;
    if (supabase == null) {
      _notifications[idx].isRead = true;
      notifyListeners();
      return;
    }

    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', id);

      _notifications[idx].isRead = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to mark notification as read: $e');
      _errorMessage = 'Failed to mark notification as read: $e';
      notifyListeners();
    }
  }

  Future<void> markAllAsRead(String role) async {
    final supabase = _supabaseOrNull;

    if (supabase == null) {
      bool changed = false;
      for (final n in _notifications) {
        if (n.targetRole == role && !n.isRead) {
          n.isRead = true;
          changed = true;
        }
      }
      if (changed) notifyListeners();
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      if (role == 'owner') {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .eq('target_role', 'owner')
            .eq('is_read', false);
      } else {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .eq('target_role', 'customer')
            .eq('target_user_id', user.id)
            .eq('is_read', false);
      }

      bool changed = false;
      for (final n in _notifications) {
        if (n.targetRole == role && !n.isRead) {
          n.isRead = true;
          changed = true;
        }
      }
      if (changed) notifyListeners();
    } catch (e) {
      debugPrint('Failed to mark all notifications as read: $e');
      _errorMessage = 'Failed to mark all notifications as read: $e';
      notifyListeners();
    }
  }
}