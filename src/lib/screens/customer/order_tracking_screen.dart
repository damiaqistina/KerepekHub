import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../models/order_model.dart';

/// UI-04: Order Status & Location Tracking.
///
/// The seller location is fixed at Plaza Merdeka. Delivery orders use the
/// customer's saved coordinates to request a driving route from OSRM.
class OrderTrackingScreen extends StatefulWidget {
  final OrderRecord order;

  const OrderTrackingScreen({super.key, required this.order});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  static const Color _ink = Color(0xFF222222);
  static const Color _muted = Color(0xFF777777);
  static const Color _line = Color(0xFFE3E3E3);

  static const LatLng _sellerLocation = LatLng(1.5585742, 110.3440170);
  static const String _sellerAddress =
      'Plaza Merdeka Shopping Centre, 88 Pearl Street, 93000 Kuching, Sarawak';

  late Future<_RouteResult?> _routeFuture;

  bool get _isCollection =>
      widget.order.deliveryMethod.toLowerCase().contains('collection');

  LatLng? get _customerLocation {
    final latitude = widget.order.latitude;
    final longitude = widget.order.longitude;
    if (latitude == null || longitude == null) return null;
    return LatLng(latitude, longitude);
  }

  List<String> get _stages => _isCollection
      ? ['Preparing', 'Ready for collection', 'Collected']
      : ['Preparing', 'Out for delivery', 'Delivered'];

  int get _currentStage {
    final status = widget.order.orderStatus.toLowerCase();
    if (status.contains('collected')) return 2;
    if (status.contains('collect') && status.contains('ready')) return 1;
    if (status == 'ready for collection') return 1;
    if (status.contains('out for delivery') || status.contains('delivering')) {
      return 1;
    }
    if (status.contains('deliver') || status.contains('completed')) return 2;
    if (status.contains('prepar')) return 0;
    return 0;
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
  void initState() {
    super.initState();
    _routeFuture = _loadRoute();
  }

  Future<_RouteResult?> _loadRoute() async {
    final destination = _customerLocation;
    if (_isCollection || destination == null) return null;

    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/'
          '${_sellerLocation.longitude},${_sellerLocation.latitude};'
          '${destination.longitude},${destination.latitude}',
      {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      },
    );

    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) {
        throw Exception('Routing service returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['code'] != 'Ok') {
        throw Exception('No driving route was found.');
      }

      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) throw Exception('No route was returned.');

      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>;
      final coordinates = geometry['coordinates'] as List<dynamic>;

      final points = coordinates.map((coordinate) {
        final pair = coordinate as List<dynamic>;
        return LatLng(
          (pair[1] as num).toDouble(),
          (pair[0] as num).toDouble(),
        );
      }).toList();

      return _RouteResult(
        points: points,
        distanceKm: (route['distance'] as num).toDouble() / 1000,
        durationMinutes: (route['duration'] as num).toDouble() / 60,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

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
          style: const TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order ${order.orderId}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  order.orderDate,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _statusBanner(),
            const SizedBox(height: 14),
            _mapSection(),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _headline,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _statusDescription,
              style: const TextStyle(fontSize: 12, color: _ink),
            ),
            const SizedBox(height: 5),
            const Text(
              'Seller location: Plaza Merdeka Shopping Centre',
              style: TextStyle(fontSize: 10, color: _muted),
            ),
          ],
        ),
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

    if (customer == null) {
      return _buildMap(
        destination: null,
        route: null,
        extraInfo:
            'Customer delivery coordinates are missing. Please select a map location during checkout.',
      );
    }

    return FutureBuilder<_RouteResult?>(
      future: _routeFuture,
      builder: (context, snapshot) {
        final route = snapshot.data;
        final loading = snapshot.connectionState == ConnectionState.waiting;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMap(
              destination: customer,
              route: route,
              extraInfo: loading
                  ? 'Calculating driving route...'
                  : route == null
                      ? 'Route unavailable. Both locations are shown on the map.'
                      : 'Driving distance: ${route.distanceKm.toStringAsFixed(1)} km · '
                          'Estimated time: ${route.durationMinutes.round()} min',
            ),
            if (snapshot.hasError || (!loading && route == null))
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _routeFuture = _loadRoute();
                    });
                  },
                  child: const Text('Retry route'),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMap({
    required LatLng? destination,
    required _RouteResult? route,
    required String extraInfo,
  }) {
    final markers = <Marker>[
      Marker(
        point: _sellerLocation,
        width: 150,
        height: 62,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.store, color: Colors.blue, size: 30),
            Text(
              'Seller / Pickup',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                backgroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
      if (destination != null)
        Marker(
          point: destination,
          width: 130,
          height: 58,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on, color: Colors.red, size: 34),
              Text(
                'Your location',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
    ];

    final center = destination == null
        ? _sellerLocation
        : LatLng(
            (_sellerLocation.latitude + destination.latitude) / 2,
            (_sellerLocation.longitude + destination.longitude) / 2,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 250,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: destination == null ? 16 : 12,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.kerepekhub.app',
                ),
                if (route != null && route.points.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: route.points,
                        strokeWidth: 5,
                        color: Colors.blue,
                      ),
                    ],
                  ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          extraInfo,
          style: const TextStyle(fontSize: 11, color: _muted),
        ),
      ],
    );
  }

  Widget _progressTimeline() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(_stages.length, (index) {
          final complete = index < _currentStage;
          final current = index == _currentStage;
          final active = complete || current;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Column(
                  children: [
                    Container(
                      width: 17,
                      height: 17,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: complete ? _ink : Colors.white,
                        border: Border.all(
                          color: active ? _ink : const Color(0xFFCCCCCC),
                          width: current ? 3 : 1,
                        ),
                      ),
                      child: complete
                          ? const Icon(Icons.check,
                              size: 10, color: Colors.white)
                          : null,
                    ),
                    if (index != _stages.length - 1)
                      Container(
                        width: 1.5,
                        height: 42,
                        color: complete ? _ink : _line,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 1, bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _stages[index],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _ink,
                            ),
                          ),
                          if (current) ...[
                            const SizedBox(width: 7),
                            const Text(
                              '• CURRENT',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: _muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        complete
                            ? 'Completed'
                            : current
                                ? 'In progress'
                                : 'Waiting',
                        style: const TextStyle(fontSize: 10, color: _muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      );

  Widget _destinationCard() => _infoCard(
        title: _isCollection ? 'Collection point' : 'Delivering to',
        children: [
          Text(
            _isCollection ? _sellerAddress : widget.order.address,
            style: const TextStyle(fontSize: 11, color: _ink),
          ),
          const SizedBox(height: 4),
          Text(
            _isCollection
                ? 'Please show your order number when you arrive.'
                : 'Delivery method: Doorstep delivery',
            style: const TextStyle(fontSize: 10, color: _muted),
          ),
        ],
      );

  Widget _itemsCard() => _infoCard(
        title:
            'Your items · ${widget.order.items.fold<int>(0, (sum, item) => sum + item.quantity)}',
        children: [
          ...widget.order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.product.name} ${item.selectedSize} × ${item.quantity}',
                      style: const TextStyle(fontSize: 11, color: _ink),
                    ),
                  ),
                  Text(
                    'RM${item.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 11, color: _ink),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              Text(
                'RM${widget.order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      );

  Widget _infoCard({
    required String title,
    required List<Widget> children,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );
}

class _RouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final double durationMinutes;

  const _RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}
