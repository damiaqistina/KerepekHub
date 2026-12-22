import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/order_model.dart';

/// UI-04: Order Status & Location Tracking.
/// Coordinates are optional because the current sample OrderRecord data does
/// not contain destination coordinates yet. When coordinates are supplied by
/// Supabase, the embedded Google Map and destination marker are displayed.
class OrderTrackingScreen extends StatelessWidget {
  final OrderRecord order;

  const OrderTrackingScreen({super.key, required this.order});

  static const Color _ink = Color(0xFF222222);
  static const Color _muted = Color(0xFF777777);
  static const Color _line = Color(0xFFE3E3E3);

  bool get _isCollection => order.deliveryMethod.toLowerCase().contains('collection');

  List<String> get _stages => _isCollection
      ? ['Preparing', 'Ready for collection', 'Collected']
      : ['Preparing', 'Out for delivery', 'Delivered'];

  int get _currentStage {
    final status = order.orderStatus.toLowerCase();
    if (status.contains('collected')) return 2;
    if (status.contains('collect') && status.contains('ready')) return 1;
    if (status == 'ready for collection') return 1;
    if (status.contains('out for delivery') || status.contains('delivering')) return 1;
    if (status.contains('deliver') || status.contains('completed')) return 2;
    if (status.contains('prepar')) return 0;
    return 0; // pending / order taken
  }

  String get _headline {
    if (_isCollection) {
      return _currentStage == 0
          ? 'Your order is being prepared'
          : _currentStage == 1
              ? 'Ready for collection'
              : 'Order collected';
    }
    return _currentStage == 0
        ? 'Your order is being prepared'
        : _currentStage == 1
            ? 'Your order is on its way'
            : 'Order delivered';
  }

  String get _statusDescription {
    if (_isCollection) {
      return _currentStage == 1
          ? 'Please collect your order before 6:00 PM.'
          : _currentStage == 2
              ? 'Your order has been collected.'
              : 'We are preparing your snacks.';
    }
    return _currentStage == 1
        ? 'Your order is on its way to your address.'
        : _currentStage == 2
            ? 'Your order has been delivered.'
            : 'We are preparing your snacks.';
  }

  @override
  Widget build(BuildContext context) {
    final hasCoordinates = order.latitude != null && order.longitude != null;
    final destination = hasCoordinates
        ? LatLng(order.latitude!, order.longitude!)
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isCollection ? 'Track collection' : 'Track delivery',
          style: const TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Order ${order.orderId}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text(order.orderDate, style: const TextStyle(fontSize: 11, color: _muted)),
              ],
            ),
            const SizedBox(height: 12),
            _statusBanner(),
            const SizedBox(height: 14),
            _mapSection(destination),
            const SizedBox(height: 18),
            _progressTimeline(),
            const SizedBox(height: 18),
            _destinationCard(),
            const SizedBox(height: 12),
            _itemsCard(),
          ],
        ),
      ),
    );
  }

  Widget _statusBanner() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_headline, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
          const SizedBox(height: 5),
          Text(_statusDescription, style: const TextStyle(fontSize: 12, color: _ink)),
          const SizedBox(height: 5),
          const Text('Last updated just now', style: TextStyle(fontSize: 10, color: _muted)),
          if (!_isCollection && _currentStage == 1) ...[
            const SizedBox(height: 10),
            Row(children: const [
              Icon(Icons.route_outlined, size: 16, color: _ink),
              SizedBox(width: 6),
              Text('Live seller location and ETA will appear here when available.', style: TextStyle(fontSize: 10, color: _muted)),
            ]),
          ],
        ]),
      );

  Widget _mapSection(LatLng? destination) {
    if (destination == null) {
      return Container(
        height: 178,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F1F0),
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(children: [
          const Center(child: Icon(Icons.map_outlined, size: 48, color: Color(0xFF9A9A9A))),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .95), borderRadius: BorderRadius.circular(6)),
              child: const Text('Map location will appear once destination coordinates are available.', style: TextStyle(fontSize: 11, color: _muted), textAlign: TextAlign.center),
            ),
          ),
        ]),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 210,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: destination, zoom: 15),
          markers: {
            Marker(
              markerId: const MarkerId('order-destination'),
              position: destination,
              infoWindow: InfoWindow(title: _isCollection ? 'Collection point' : 'Delivery address', snippet: order.address),
            ),
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: true,
          mapToolbarEnabled: false,
        ),
      ),
    );
  }

  Widget _progressTimeline() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(_stages.length, (index) {
          final complete = index < _currentStage;
          final current = index == _currentStage;
          final active = complete || current;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 28,
              child: Column(children: [
                Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: complete ? _ink : Colors.white,
                    border: Border.all(color: active ? _ink : const Color(0xFFCCCCCC), width: current ? 3 : 1),
                  ),
                  child: complete ? const Icon(Icons.check, size: 10, color: Colors.white) : null,
                ),
                if (index != _stages.length - 1)
                  Container(width: 1.5, height: 42, color: complete ? _ink : _line),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1, bottom: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(_stages[index], style: TextStyle(fontSize: 12, fontWeight: current ? FontWeight.w700 : FontWeight.w500, color: _ink)),
                    if (current) ...[
                      const SizedBox(width: 7),
                      const Text('• CURRENT', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: _muted)),
                    ],
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    complete ? 'Completed' : current ? 'In progress' : 'Waiting',
                    style: const TextStyle(fontSize: 10, color: _muted),
                  ),
                ]),
              ),
            ),
          ]);
        }),
      );

  Widget _destinationCard() => _infoCard(
        title: _isCollection ? 'Collection point' : 'Delivering to',
        children: [
          Text(order.address, style: const TextStyle(fontSize: 11, color: _ink)),
          const SizedBox(height: 4),
          Text(
            _isCollection ? 'Please show your order number when you arrive.' : 'Delivery method: Doorstep delivery',
            style: const TextStyle(fontSize: 10, color: _muted),
          ),
        ],
      );

  Widget _itemsCard() => _infoCard(
        title: 'Your items · ${order.items.fold<int>(0, (sum, item) => sum + item.quantity)}',
        children: [
          ...order.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(children: [
                  Expanded(child: Text('${item.product.name} ${item.product.size} × ${item.quantity}', style: const TextStyle(fontSize: 11, color: _ink))),
                  Text('RM${item.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, color: _ink)),
                ]),
              )),
          const Divider(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            Text('RM${order.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ],
      );

  Widget _infoCard({required String title, required List<Widget> children}) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border.all(color: _line), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _ink)),
          const SizedBox(height: 8),
          ...children,
        ]),
      );
}
