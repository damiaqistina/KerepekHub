class Payment {
  Payment(
    this.paymentID,
    this.orderID,
    this.customerName,
    this.amount,
    this.receiptURL,
    this.receiptType,
    this.isReceiptCorrupted, {
    this.paymentMethod = '',
    this.deliveryMethod = '',
  });

  final String paymentID;
  final String orderID;
  final String customerName;
  final double amount;

  // Private storage path
  final String receiptURL;
  final String receiptType;
  final bool isReceiptCorrupted;
  final String paymentMethod;
  final String deliveryMethod;

  String paymentStatus = 'Pending verification';
  String orderStatus = 'Pending';
  String verifiedAt = '';
  String rejectReason = '';
  String customerNotification = '';

  bool get isCash => paymentMethod.toLowerCase() == 'cash';

  bool get isPending =>
      paymentStatus == 'Pending verification' ||
      paymentStatus == 'Pending cash payment';

  String get displayOrderID =>
      orderID.length >= 8 &&
          orderID.contains('-') &&
          !orderID.startsWith('ORD-')
      ? 'ORD-${orderID.substring(0, 8).toUpperCase()}'
      : orderID;

  factory Payment.fromOrder(Map<String, dynamic> row) {
    final id = row['id'].toString();
    final path = row['payment_receipt_path']?.toString() ?? '';
    final method = row['payment_method']?.toString() ?? '';
    final profile = row['profiles'] as Map<String, dynamic>?;
    final profileName =
        '${profile?['first_name'] ?? ''}${profile?['last_name'] ?? ''}'.trim();
    final name = profileName.isNotEmpty
        ? profileName
        : (row['customer_name']?.toString() ?? '').trim();
        
    final payment = Payment(
      id,
      id,
      name.isEmpty ? 'Customer' : name,
      double.tryParse(row['total_amount']?.toString() ?? '') ?? 0.0,
      path,
      path.isEmpty
          ? 'none'
          : path.toLowerCase().endsWith('.pdf')
          ? 'pdf'
          : 'image',

      false,
      paymentMethod: method,
      deliveryMethod: row['delivery_method']?.toString() ?? '',
    );

    payment.paymentStatus =
        row['payment_status']?.toString() ??
        (method.toLowerCase() == 'cash'
            ? 'Pending cash payment'
            : 'Pending verification');
    payment.orderStatus = row['order_status']?.toString() ?? 'Pending';
    payment.verifiedAt = row['payment_verified_at']?.toString() ?? '';
    payment.rejectReason = row['payment_reject_reason']?.toString() ?? '';
    return payment;
  }
}
