
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/cart_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../models/order_model.dart';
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

  static const double deliveryFee = 4.00;

  static const String collectionAddress =
      'Plaza Merdeka Shopping Centre, 88 Pearl Street, 93000 Kuching, Sarawak';

  double get _currentDeliveryFee =>
      _deliveryMethod == 'Delivery' ? deliveryFee : 0.0;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _selectDeliveryLocation() async {
  final result = await Navigator.push<({
    LatLng location,
    String address,
  })>(
    context,
    MaterialPageRoute(
      builder: (context) => const LocationPickerScreen(),
    ),
  );

  if (result != null) {
    setState(() {
      _selectedDeliveryLocation = result.location;
      _addressController.text = result.address;
    });
  }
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

  String _timeLabel(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:$minute $period';
  }

  Future<void> _placeOrder(CartProvider cart) async {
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
    final orderDate =
        '${now.day.toString().padLeft(2, '0')} '
        '${_monthName(now.month)} ${now.year}, ${_timeLabel(now)}';

    final isDelivery = _deliveryMethod == 'Delivery';
    final orderAddress = isDelivery
        ? _addressController.text.trim()
        : collectionAddress;

    try {
      final supabase = Supabase.instance.client;

      // Save the main order. The user_id column uses auth.uid() as its default.
      final orderResponse = await supabase
          .from('orders')
          .insert({
            'delivery_method': isDelivery
                ? 'Doorstep Delivery'
                : 'Self-collection',
            'delivery_address': orderAddress,
            'latitude': isDelivery
                ? _selectedDeliveryLocation!.latitude
                : null,
            'longitude': isDelivery
                ? _selectedDeliveryLocation!.longitude
                : null,
            'order_status': 'Order taken',
            'total_amount': orderTotal,
          })
          .select('id')
          .single();

      final dbOrderId = orderResponse['id'].toString();

      // Save the products included in this order.
      await supabase.from('order_items').insert(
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

      final displayOrderId =
          'ORD-${dbOrderId.substring(0, 8).toUpperCase()}';

      final orderRecord = OrderRecord(
        orderId: dbOrderId,
        orderDate: orderDate,
        deliveryMethod: isDelivery
            ? 'Doorstep Delivery'
            : 'Self-collection',
        address: orderAddress,
        latitude: isDelivery
            ? _selectedDeliveryLocation?.latitude
            : null,
        longitude: isDelivery
            ? _selectedDeliveryLocation?.longitude
            : null,
        orderStatus: 'Order taken',
        categoryTab: 'Active',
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
      cart.clearCart();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ConfirmationScreen(
            customerName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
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
        groupValue: _deliveryMethod,
        activeColor: Colors.black,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11),
        ),
        onChanged: (value) {
          if (value == null) return;
          setState(() => _deliveryMethod = value);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isDelivery = _deliveryMethod == 'Delivery';

    final total = cart.totalAmount + _currentDeliveryFee;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: cart.items.isEmpty
          ? const Center(
              child: Text('Your cart is empty.'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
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

                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Please enter your name'
                              : null,
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Please enter your phone number'
                              : null,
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

                    _deliveryOption(
                      value: 'Self-collection',
                      title: 'Self-collection - Free',
                      subtitle:
                          'Collection point: $collectionAddress\n'
                          'Open today: 9:00 AM - 6:00 PM',
                    ),

                    _deliveryOption(
                      value: 'Delivery',
                      title: 'Delivery - RM4.00',
                      subtitle: 'Delivered to your doorstep.',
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
                          hintText: 'Select a map location to fill this automatically',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (_deliveryMethod == 'Delivery' &&
                              (value == null || value.trim().isEmpty)) {
                            return 'Please enter your delivery address';
                          }
                          return null;
                        },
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
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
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
                                '${item.product.name} '
                                '(${item.selectedSize}) x ${item.quantity}',
                              ),
                            ),
                            Text(
                              'RM ${item.subtotal.toStringAsFixed(2)}',
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 28),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal'),
                        Text(
                          'RM ${cart.totalAmount.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Delivery fee'),
                        Text(
                          'RM ${_currentDeliveryFee.toStringAsFixed(2)}',
                        ),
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

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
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
