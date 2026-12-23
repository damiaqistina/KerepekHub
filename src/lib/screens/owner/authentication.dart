import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'receipt_verification.dart';

class PaymentProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final List<Payment> _payments = [];
  bool _ownerLogin = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;
  int _loadGeneration = 0;

  static const _columns =
      'id,customer_name,user_id,total_amount,delivery_method,order_status,'
      'payment_method,payment_status,payment_receipt_path,'
      'payment_reject_reason,payment_verified_at';

  bool get ownerLogin => _ownerLogin;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Payment> get payments => List.unmodifiable(_payments);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<bool> _isOwner() async {
    if (_supabase.auth.currentUser == null) return false;
    final result = await _supabase.rpc('kerepek_is_owner');
    return result == true;
  }

  // Retrieve customer name from profiles
  Future<Payment> _mapPayment(Map<String, dynamic> row) async {
    final userId = row['user_id'];
    if (userId != null) {
      final profile = await _supabase
          .from('profiles')
          .select('first_name, last_name')
          .eq('id', userId)
          .maybeSingle();
      row = {...row, 'profiles': profile};
    }
    return Payment.fromOrder(row);
  }

  void setOwnerLogin(bool status) {
    if (status) {
      loadPayments();
    } else {
      _loadGeneration++;
      _payments.clear();
      _ownerLogin = false;
      _isLoading = false;
      _errorMessage = null;
      _notify();
    }
  }

  Future<void> loadPayments() async {
    final generation = ++_loadGeneration;
    _isLoading = true;
    _errorMessage = null;
    _payments.clear();
    _ownerLogin = false;
    _notify();

    try {
      final owner = await _isOwner();
      if (_disposed || generation != _loadGeneration) return;
      _ownerLogin = owner;
      if (!owner) return;

      final rows = await _supabase.from('orders').select(_columns);
      if (_disposed || generation != _loadGeneration) return;

      final payments = await Future.wait(
        rows
            .where((row) => row['payment_method'] != null)
            .map((row) => _mapPayment(row)),
      );

      if (_disposed || generation != _loadGeneration) return;
      _payments.addAll(payments);
    } catch (error) {
      if (generation != _loadGeneration || _disposed) return;
      _errorMessage = 'Unable to load payments: $error';
    } finally {
      if (generation == _loadGeneration && !_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<String> getReceiptUrl(Payment payment) async {
    if (!await _isOwner()) {
      throw Exception('Only authorised business owners can view receipts.');
    }
    if (payment.receiptURL.isEmpty) {
      throw Exception('No receipt has been uploaded.');
    }
    return _supabase.storage
        .from('Payment Receipts')
        .createSignedUrl(payment.receiptURL, 300);
  }

  Future<void> verifyPayment(String orderID) =>
      _updatePayment(orderID, 'Verified');

  Future<void> rejectPayment(String orderID, String reason) =>
      _updatePayment(orderID, 'Rejected', reason: reason);

  Future<void> _updatePayment(
    String orderID,
    String status, {
    String? reason,
  }) async {
    final generation = _loadGeneration;
    if (!await _isOwner()) {
      throw Exception('Only authorised business owners can verify payments.');
    }

    if (_disposed || generation != _loadGeneration) return;

    final index = _payments.indexWhere((p) => p.orderID == orderID);
    if (index == -1) throw Exception('Order not found. Refresh the list.');

    final payment = _payments[index];
    if (!payment.isPending) {
      throw Exception('This payment has already been reviewed.');
    }
    if (payment.isCash && status == 'Rejected') {
      throw Exception('Cash payments remain pending until received.');
    }
    if (status == 'Rejected' && (reason?.trim().isEmpty ?? true)) {
      throw Exception('Please provide a rejection reason.');
    }

    // Update payment status in Supabase
    final row = await _supabase
        .from('orders')
        .update({
          'payment_status': status,
          'payment_reject_reason': status == 'Rejected' ? reason!.trim() : null,
          'payment_verified_at': status == 'Verified'
              ? DateTime.now().toUtc().toIso8601String()
              : null,
        })
        .eq('id', orderID)
        .eq('payment_status', payment.paymentStatus)
        .select(_columns)
        .maybeSingle();

    if (row == null) {
      throw Exception(
        'Payment was not updated. Refresh the list and try again.',
      );
    }

    if (_disposed || generation != _loadGeneration) return;
    final updatedPayment = Payment.fromOrder({
      ...row,
      'customer_name': payment.customerName,
    });

    // Update the local payment list
    final currentIndex = _payments.indexWhere((p) => p.orderID == orderID);
    if (currentIndex != -1) _payments[currentIndex] = updatedPayment;

    // Notify UI of changes
    _notify();
  }
}
