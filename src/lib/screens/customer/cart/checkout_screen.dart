import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:file_picker/file_picker.dart';

import '../../../models/order_model.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/order_provider.dart';
import 'confirmation_screen.dart';
import 'location_picker_screen.dart';
import '../../../widgets/kerepekhub_app_bar.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  String _deliveryMethod = 'Self-collection';
  LatLng? _selectedDeliveryLocation;

  // Payments options
  String _paymentMethod = 'Cash';
  PlatformFile? _paymentReceipt;
  Uint8List? _receiptBytes;
  bool _isPlacingOrder = false;

  bool get _isQRPayment => _paymentMethod == 'QR Payment';

  static const _receiptTypes = {
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'pdf': 'application/pdf',
  };

  static const double _deliveryFee = 4.00;

  static const String _collectionAddress =
      'Plaza Merdeka Shopping Centre, 88 Pearl Street, 93000 Kuching, Sarawak';

  double get _currentDeliveryFee =>
      _deliveryMethod == 'Delivery' ? _deliveryFee : 0.0;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // Customer name validation
  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your full name';
    if (trimmed.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z\s'\-]+$").hasMatch(trimmed)) {
      return 'Name can only contain letters and spaces';
    }
    return null;
  }

  // Phone number validation
  String? _validatePhone(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.isEmpty) return 'Please enter your phone number';

    if (!RegExp(r'^(\+?6?01)[0-46-9][0-9]{7,8}$').hasMatch(cleaned) &&
        !RegExp(r'^[0-9]{9,12}$').hasMatch(cleaned)) {
      return 'Enter a valid phone number (e.g. 012-3456789)';
    }
    return null;
  }

  // Address validation
  String? _validateAddress(String? value) {
    if (_deliveryMethod != 'Delivery') return null;

    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your delivery address';
    if (trimmed.length < 10) {
      return 'Please provide a complete delivery address';
    }
    return null;
  }

  // Select delivery location
  Future<void> _selectDeliveryLocation() async {
    final result = await Navigator.push<({LatLng location, String address})>(
      context,
      MaterialPageRoute(builder: (_) => const LocationPickerScreen()),
    );

    if (!mounted || result == null) return;

    setState(() {
      _selectedDeliveryLocation = result.location;
      _addressController.text = result.address;
    });
  }

  // Select payment receipt from photos
  Future<void> _pickPaymentReceipt() async {
    try {
      final receipt = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpeg', 'png', 'pdf'],
      );

      if (!mounted || receipt == null) return;

      final bytes = await receipt.readAsBytes();

      if (!mounted || !_isQRPayment || _isPlacingOrder) {
        return;
      }

      if (bytes.length > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Receipt must be smaller than 5MB.'),
          ),
        );
        return;
      }

      setState(() {
        _paymentReceipt = receipt;
        _receiptBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select payment receipt: $error'),
        ),
      );
    }
  }

  // Upload payment receipt to Supabase
  Future<String> _uploadPaymentReceipt(SupabaseClient supabase) async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please login before placing an order.');
    }
    if (_paymentReceipt == null || _receiptBytes == null) {
      throw Exception('Payment receipt is required.');
    }

    final extension = _paymentReceipt!.name.split('.').last.toLowerCase();
    final filePath =
        '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';

    await supabase.storage
        .from('Payment Receipts')
        .uploadBinary(
          filePath,
          _receiptBytes!,
          fileOptions: FileOptions(
            contentType: _receiptTypes[extension],
            upsert: false,
          ),
        );

    return filePath;
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month - 1];
  }

  String _timeLabel(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final period = time.hour >= 12 ? 'pm' : 'am';
    return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  // Place order
  Future<void> _placeOrder(CartProvider cart) async {
    if (cart.items.isEmpty) return;
    if (!_formKey.currentState!.validate()) return;

    final isDelivery = _deliveryMethod == 'Delivery';

    if (isDelivery && _selectedDeliveryLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your delivery location on the map.'),
        ),
      );
      return;
    }

    // Payment receipt validation
    if (_isQRPayment && _paymentReceipt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please upload your payment receipt before placing an order.',
          ),
        ),
      );
      return;
    }

    final customerName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final orderItems = cart.items.values.toList();
    final orderTotal = cart.totalAmount + _currentDeliveryFee;

    final paymentMethod = _paymentMethod;
    final isQRPayment = _isQRPayment;
    final paymentStatus = isQRPayment
        ? 'Pending verification'
        : 'Pending cash payment';

    final now = DateTime.now();

    final orderDate =
        '${now.day.toString().padLeft(2, '0')} ${_monthName(now.month)} '
        '${now.year}, ${_timeLabel(now)}';

    final scheduledDate =
        '${now.day.toString().padLeft(2, '0')} ${_monthName(now.month)} '
        '${now.year}';

    final orderAddress = isDelivery
        ? _addressController.text.trim()
        : _collectionAddress;

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final supabase = Supabase.instance.client;
      final currentUser = supabase.auth.currentUser;

      String? receiptPath;

      // Upload a receipt only for QR payments
      if (isQRPayment) {
        receiptPath = await _uploadPaymentReceipt(supabase);
      }

      // Save the main order. The user_id column uses auth.uid() as its default.
      final orderResponse = await supabase
          .from('orders')
          .insert({
            'delivery_method': isDelivery
                ? 'Doorstep Delivery'
                : 'Self-collection',
            'delivery_address': orderAddress,
            'latitude': isDelivery ? _selectedDeliveryLocation!.latitude : null,
            'longitude': isDelivery
                ? _selectedDeliveryLocation!.longitude
                : null,
            'order_status': 'Order taken',
            'total_amount': orderTotal,
            'customer_name': customerName,

            // Payment information
            'payment_method': paymentMethod,
            'payment_status': paymentStatus,
            'payment_receipt_path': receiptPath,
          })
          .select('id')
          .single();

      final dbOrderId = orderResponse['id'].toString();
      final displayOrderId = 'ORD-${dbOrderId.substring(0, 8).toUpperCase()}';

      // Save the individual products belonging to this order.
      await supabase
          .from('order_items')
          .insert(
            orderItems.map((item) {
              return {
                'order_id': dbOrderId,
                'product_id': item.product.id,
                'quantity': item.quantity,
                'unit_price': item.unitPrice,
                'selected_size': item.selectedSize,
              };
            }).toList(),
          );

      // Update stock count for each purchased product.
      for (final item in orderItems) {
        final currentProduct = await supabase
            .from('products')
            .select('stock_count')
            .eq('id', item.product.id)
            .single();

        final currentStock =
            (currentProduct['stock_count'] as num?)?.toInt() ?? 0;
        final newStock = (currentStock - item.quantity).clamp(0, currentStock);

        await supabase
            .from('products')
            .update({'stock_count': newStock})
            .eq('id', item.product.id);
      }

      // Create the local order record used by the app's existing UI.
      final orderRecord = OrderRecord(
        orderId: dbOrderId,
        customerName: customerName,
        phoneNumber: phone,
        orderDate: orderDate,
        scheduledDate: scheduledDate,
        deliveryMethod: isDelivery ? 'Doorstep Delivery' : 'Self-collection',
        address: orderAddress,
        deliveryArea: isDelivery ? 'Kuching Central' : 'Serooja Pickup',
        latitude: isDelivery ? _selectedDeliveryLocation?.latitude : null,
        longitude: isDelivery ? _selectedDeliveryLocation?.longitude : null,
        orderStatus: 'Order taken',
        isPaymentVerified: false,
        categoryTab: 'Active',
        totalAmount: orderTotal,
        items: orderItems.map<OrderLineItem>((item) {
          return OrderLineItem(
            product: item.product,
            quantity: item.quantity,
            selectedSize: item.selectedSize,
            purchasedUnitPrice: item.unitPrice,
          );
        }).toList(),
      );

      if (!mounted) return;

      context.read<OrderProvider>().addOrder(orderRecord);

      final notificationProvider = context.read<NotificationProvider>();

      // Owner notification (persisted to Supabase)
      await notificationProvider.addNotification(
        title: 'New Order Received',
        message:
            '$displayOrderId placed by $customerName '
            '(RM${orderTotal.toStringAsFixed(2)}).',
        targetRole: 'owner',
        orderId: dbOrderId,
      );

      // Customer notification (persisted to Supabase)
      await notificationProvider.addNotification(
        title: 'Order Placed',
        message: isQRPayment
            ? 'Your order $displayOrderId has been submitted and is awaiting verification.'
            : isDelivery
                ? 'Your order $displayOrderId has been submitted. Please pay upon delivery.'
                : 'Your order $displayOrderId has been submitted. Please pay during collection.',
        targetRole: 'customer',
        targetUserId: currentUser?.id,
        orderId: dbOrderId,
      );

      cart.clearCart();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ConfirmationScreen(
            customerName: customerName,
            phone: phone,
            address: orderAddress,
            orderItems: orderItems,
            totalAmount: orderTotal,
            orderId: displayOrderId,
            order: orderRecord,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to place order: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  Widget _deliveryOption({
    required String value,
    required String title,
    required String subtitle,
  }) {
    final selected = _deliveryMethod == value;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(
          color: selected ? Colors.black : Colors.grey.shade400,
          width: selected ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: RadioListTile<String>(
        value: value,
        activeColor: Colors.black,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
      ),
    );
  }

  // Payment section
  Widget _buildPaymentSection(double total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Method',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        // Payment method selection (Cash or QR for both Self-collection and Delivery)
        RadioGroup<String>(
          groupValue: _paymentMethod,
          onChanged: (value) {
            if (value == null || _isPlacingOrder) return;

            setState(() {
              _paymentMethod = value;

              if (value == 'Cash') {
                _paymentReceipt = null;
                _receiptBytes = null;
              }
            });
          },
          child: Column(
            children: [
              RadioListTile<String>(
                title: const Text('Cash'),
                subtitle: Text(
                  _deliveryMethod == 'Delivery'
                      ? 'Pay upon delivery'
                      : 'Pay during collection',
                ),
                value: 'Cash',
              ),
              RadioListTile<String>(
                title: const Text('QR Payment'),
                subtitle: Text(
                  _deliveryMethod == 'Delivery'
                      ? 'Pay before delivery'
                      : 'Pay before collection',
                ),
                value: 'QR Payment',
              ),
            ],
          ),
        ),

        // QR payment section
        if (_isQRPayment) ...[
          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blueGrey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                const Text(
                  'Scan to Pay',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text(
                  'RM ${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),
                Image.asset(
                  'assets/images/qr.png',
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 12),
                const Text(
                  'Please scan the QR code to complete your payment and upload your payment receipt.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Payment Receipt',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          // Receipt preview
          if (_receiptBytes != null) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _paymentReceipt!.name.toLowerCase().endsWith('.pdf')
                    ? ListTile(
                        leading: const Icon(
                          Icons.picture_as_pdf,
                          color: Colors.red,
                          size: 40,
                        ),
                        title: Text(_paymentReceipt!.name),
                        subtitle: const Text('PDF payment receipt'),
                      )
                    : Image.memory(
                        _receiptBytes!,
                        height: 180,
                        fit: BoxFit.contain,
                      ),
              ),
            ),

            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 18),

                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Receipt selected successfully.',
                    style: TextStyle(color: Colors.green, fontSize: 13),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
          ],

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isPlacingOrder ? null : _pickPaymentReceipt,
              icon: const Icon(Icons.upload_file),
              label: Text(
                _paymentReceipt == null
                    ? 'Upload Payment Receipt'
                    : 'Change Payment Receipt',
              ),
            ),
          ),

          const SizedBox(height: 8),
          const Text(
            'Your payment will be verified by the owner.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],

        // Cash payment reminder
        if (_paymentMethod == 'Cash') ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.orange),

                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _deliveryMethod == 'Delivery'
                        ? 'Please ensure that you bring enough cash of your total purchase RM ${total.toStringAsFixed(2)} upon delivery.'
                        : 'Please ensure that you bring enough cash of your total purchase RM ${total.toStringAsFixed(2)} when collecting your order.',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isDelivery = _deliveryMethod == 'Delivery';
    final total = cart.totalAmount + _currentDeliveryFee;

    return Scaffold(
      appBar: const KerepekHubAppBar(screenName: 'Checkout'),
      body: cart.items.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : AbsorbPointer(
              absorbing: _isPlacingOrder,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Customer Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Customer name
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          hintText: 'e.g. Ahmad Ali',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateName,
                      ),

                      const SizedBox(height: 14),

                      // Phone number
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: 'e.g. 012-3456789',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validatePhone,
                      ),

                      const SizedBox(height: 28),
                      const Text(
                        'Choose delivery method:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Delivery method options
                      RadioGroup<String>(
                        groupValue: _deliveryMethod,
                        onChanged: (value) {
                          if (value == null || _isPlacingOrder) {
                            return;
                          }

                          setState(() {
                            _deliveryMethod = value;
                          });
                        },

                        child: Column(
                          children: [
                            _deliveryOption(
                              value: 'Self-collection',
                              title: 'Self-collection (Free)',
                              subtitle:
                                  'Collection point: $_collectionAddress\n'
                                  'Open today: 9:00 AM - 6:00 PM',
                            ),

                            _deliveryOption(
                              value: 'Delivery',
                              title: 'Delivery (RM4.00)',
                              subtitle: 'Delivered to your doorstep.',
                            ),
                          ],
                        ),
                      ),

                      // Delivery location and address
                      if (isDelivery) ...[
                        ElevatedButton.icon(
                          onPressed: _isPlacingOrder
                              ? null
                              : _selectDeliveryLocation,
                          icon: const Icon(Icons.location_on),
                          label: const Text('Select Location on Map'),
                        ),

                        if (_selectedDeliveryLocation != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Selected location:\n'
                              'Latitude: ${_selectedDeliveryLocation!.latitude.toStringAsFixed(6)}\n'
                              'Longitude: ${_selectedDeliveryLocation!.longitude.toStringAsFixed(6)}',
                            ),
                          ),

                        const SizedBox(height: 8),

                        TextFormField(
                          controller: _addressController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Delivery Address',
                            hintText: 'Street, taman/area, postcode, city',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: _validateAddress,
                        ),
                      ],

                      // Collection point information
                      if (!isDelivery) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Collection Point',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),

                              const SizedBox(height: 6),
                              const Text(_collectionAddress),
                              const SizedBox(height: 4),
                              const Text(
                                'Open today: 9:00 AM - 6:00 PM',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 28),

                      // Order summary
                      const Text(
                        'Order Summary',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),
                      ...cart.items.values.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.product.name} (${item.selectedSize}) '
                                  'x ${item.quantity}',
                                ),
                              ),
                              Text('RM ${item.subtotal.toStringAsFixed(2)}'),
                            ],
                          ),
                        ),
                      ),

                      const Divider(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal'),
                          Text('RM ${cart.totalAmount.toStringAsFixed(2)}'),
                        ],
                      ),

                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery fee'),

                          Text('RM ${_currentDeliveryFee.toStringAsFixed(2)}'),
                        ],
                      ),

                      const Divider(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            'RM ${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      // Payment section
                      _buildPaymentSection(total),

                      const SizedBox(height: 28),

                      // Place order button
                      SizedBox(
                        width: double.infinity,
                        height: 48,

                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF222222),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _isPlacingOrder
                              ? null
                              : () => _placeOrder(cart),

                          child: _isPlacingOrder
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Place Order'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}