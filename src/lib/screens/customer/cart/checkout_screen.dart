import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/order_provider.dart';
import 'confirmation_screen.dart';
import 'location_picker_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  String? _validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your full name';
    if (trimmed.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z\s'\-]+$").hasMatch(trimmed)) {
      return 'Name can only contain letters and spaces';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.isEmpty) return 'Please enter your phone number';
    if (!RegExp(r'^(\+?6?01)[0-46-9][0-9]{7,8}$').hasMatch(cleaned) &&
        !RegExp(r'^[0-9]{9,12}$').hasMatch(cleaned)) {
      return 'Enter a valid phone number (e.g. 012-3456789)';
    }
    return null;
  }

  String? _validateAddress(String? value) {
    if (_deliveryMethod != 'Delivery') return null;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your delivery address';
    if (trimmed.length < 10) {
      return 'Please provide a complete delivery address';
    }
    return null;
  }

  void _placeOrder(CartProvider cart) {
    if (cart.items.isEmpty) return;
    if (!_formKey.currentState!.validate()) return;

    if (_deliveryMethod == 'Delivery' &&
        _selectedDeliveryLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select your delivery location on the map.',
          ),
        ),
      );
      return;
    }

    final orderItems = cart.items.values.toList();
    final orderSubtotal = cart.totalAmount;
    final orderTotal = orderSubtotal + _currentDeliveryFee;
    final now = DateTime.now();
    final orderId = 'ORD-${now.microsecondsSinceEpoch.toString().substring(7)}';
    final orderDate =
        '${now.day.toString().padLeft(2, '0')} ${_monthName(now.month)} ${now.year}, ${_timeLabel(now)}';
    final scheduledDate =
        '${now.day.toString().padLeft(2, '0')} ${_monthName(now.month)} ${now.year}';

    final isDelivery = _deliveryMethod == 'Delivery';
    final orderAddress =
        isDelivery ? _addressController.text.trim() : _collectionAddress;
    final customerName = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    final orderRecord = OrderRecord(
      orderId: orderId,
      customerName: customerName,
      phoneNumber: phone,
      orderDate: orderDate,
      scheduledDate: scheduledDate,
      deliveryMethod: isDelivery ? 'Doorstep Delivery' : 'Self-collection',
      address: orderAddress,
      deliveryArea: isDelivery ? 'Kuching Central' : 'Serooja Pickup',
      orderStatus: 'Order taken',
      isPaymentVerified: false,
      categoryTab: 'Active',
      items: orderItems
          .map<OrderLineItem>(
            (item) => OrderLineItem(
              product: item.product,
              quantity: item.quantity,
              selectedSize: item.selectedSize,
              purchasedUnitPrice: item.unitPrice,
            ),
          )
          .toList(),
    );

    context.read<OrderProvider>().addOrder(orderRecord);
    context.read<NotificationProvider>().addNotification(
          title: 'New Order Received',
          message:
              '$orderId placed by $customerName (RM${orderTotal.toStringAsFixed(2)}).',
          targetRole: 'owner',
          orderId: orderId,
        );
    context.read<NotificationProvider>().addNotification(
          title: 'Order Placed',
          message:
              'Your order $orderId has been submitted and is awaiting verification.',
          targetRole: 'customer',
          orderId: orderId,
        );

    cart.clearCart();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmationScreen(
          customerName: customerName,
          phone: phone,
          address: orderAddress,
          orderItems: orderItems,
          totalAmount: orderTotal,
          orderId: orderId,
          order: orderRecord,
        ),
      ),
    );
  }

  String _monthName(int month) => const [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][month - 1];

  String _timeLabel(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour:${time.minute.toString().padLeft(2, '0')} ${time.hour >= 12 ? 'pm' : 'am'}';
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

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isDelivery = _deliveryMethod == 'Delivery';
    final total = cart.totalAmount + _currentDeliveryFee;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.items.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Customer Information',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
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
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    RadioGroup<String>(
                      groupValue: _deliveryMethod,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _deliveryMethod = value);
                      },
                      child: Column(
                        children: [
                          _deliveryOption(
                            value: 'Self-collection',
                            title: 'Self-collection (Free)',
                            subtitle:
                                'Collection point: $_collectionAddress\nOpen today: 9:00 AM - 6:00 PM',
                          ),
                          _deliveryOption(
                            value: 'Delivery',
                            title: 'Delivery (RM4.00)',
                            subtitle: 'Delivered to your doorstep.',
                          ),
                        ],
                      ),
                    ),
                    if (isDelivery) ...[
                      ElevatedButton.icon(
                        onPressed: _selectDeliveryLocation,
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
                    if (!isDelivery) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Collection Point',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 6),
                            Text(collectionAddress),
                            SizedBox(height: 4),
                            Text(
                              'Open today: 9:00 AM - 6:00 PM',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    const Text(
                      'Order Summary',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    ...cart.items.values.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.product.name} (${item.selectedSize}) x ${item.quantity}',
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
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'RM ${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF222222),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _placeOrder(cart),
                        child: const Text('Place Order'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}