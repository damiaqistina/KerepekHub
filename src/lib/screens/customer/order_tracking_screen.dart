import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../widgets/kerepekhub_app_bar.dart';

/// UI-04: Order Status & Location Tracking.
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

  OrderRecord _latestOrder(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    return provider
        .getCustomerOrdersByTab('Active')
        .followedBy(provider.getCustomerOrdersByTab('Completed'))
        .followedBy(provider.getCustomerOrdersByTab('Cancelled'))
        .firstWhere(
          (o) => o.orderId == widget.order.orderId,
          orElse: () => widget.order,
        );
  }

  bool _isCollectionFor(OrderRecord order) =>
      order.deliveryMethod.toLowerCase().contains('collection');

  LatLng? _customerLocationFor(OrderRecord order) {
    final latitude = order.latitude;
    final longitude = order.longitude;
    if (latitude == null || longitude == null) return null;
    return LatLng(latitude, longitude);
  }

  List<String> _stagesFor(bool isCollection) => isCollection
      ? ['Preparing', 'Ready for collection', 'Collected']
      : ['Preparing', 'Out for delivery', 'Delivered'];

  int _currentStageFor(OrderRecord order) {
    final status = order.orderStatus.toLowerCase();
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

  String _headlineFor(bool isCollection, int currentStage) {
    if (isCollection) {
      return currentStage == 0
          ? 'Your order is being prepared'
          : currentStage == 1
              ? 'Ready for collection'
              : 'Order collected';
    }
    return currentStage == 0
        ? 'Your order is being prepared'
        : currentStage == 1
            ? 'Your order is on its way'
            : 'Order delivered';
  }

  String _statusDescriptionFor(bool isCollection, int currentStage) {
    if (isCollection) {
      return currentStage == 1
          ? 'Please collect your order before 6:00 PM.'
          : currentStage == 2
              ? 'Your order has been collected.'
              : 'We are preparing your snacks.';
    }
    return currentStage == 1
        ? 'Your order is on its way to your address.'
        : currentStage == 2
            ? 'Your order has been delivered.'
            : 'We are preparing your snacks.';
  }

  @override
  void initState() {
    super.initState();
    _routeFuture = _loadRoute(widget.order);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().loadCustomerOrders();
      }
    });
  }

  Future<_RouteResult?> _loadRoute(OrderRecord order) async {
    final isCollection = _isCollectionFor(order);
    final destination = _customerLocationFor(order);
    if (isCollection || destination == null) return null;

    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/'
          '${_sellerLocation.longitude},${_sellerLocation.latitude};'
          '${destination.longitude},${destination.latitude}',
      {'overview': 'full', 'geometries': 'geojson', 'steps': 'false'},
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
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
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
    final order = _latestOrder(context);
    final isCollection = _isCollectionFor(order);
    final customerLocation = _customerLocationFor(order);
    final stages = _stagesFor(isCollection);
    final currentStage = _currentStageFor(order);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KerepekHubAppBar(
        screenName: 'Order Tracking',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => context.read<OrderProvider>().loadCustomerOrders(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order ${order.displayOrderId}',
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
              _statusBanner(isCollection, currentStage),
              const SizedBox(height: 14),
              _mapSection(order, isCollection, customerLocation),
              const SizedBox(height: 18),
              _progressTimeline(stages, currentStage),
              const SizedBox(height: 18),
              _destinationCard(order, isCollection),
              const SizedBox(height: 12),
              _itemsCard(order),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBanner(bool isCollection, int currentStage) => Container(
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
              _headlineFor(isCollection, currentStage),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _statusDescriptionFor(isCollection, currentStage),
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

  Widget _mapSection(
    OrderRecord order,
    bool isCollection,
    LatLng? destination,
  ) {
    if (destination == null) {
      return _buildMap(
        destination: null,
        route: null,
        extraInfo: isCollection
            ? 'Your order is available for collection at Plaza Merdeka.'
            : 'Customer delivery coordinates are missing. '
                'Please select a map location during checkout.',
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
              destination: destination,
              route: route,
              extraInfo: loading
                  ? 'Calculating driving route...'
                  : route == null
                      ? 'Route unavailable. Both locations are shown on the map.'
                      : 'Driving distance: '
                          '${route.distanceKm.toStringAsFixed(1)} km · '
                          'Estimated time: '
                          '${route.durationMinutes.round()} min',
            ),
            if (snapshot.hasError || (!loading && route == null))
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _routeFuture = _loadRoute(order);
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
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
        Text(extraInfo, style: const TextStyle(fontSize: 11, color: _muted)),
      ],
    );
  }

  Widget _progressTimeline(List<String> stages, int currentStage) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stages.length, (index) {
          final complete = index < currentStage;
          final current = index == currentStage;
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
                          ? const Icon(Icons.check, size: 10, color: Colors.white)
                          : null,
                    ),
                    if (index != stages.length - 1)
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
                            stages[index],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  current ? FontWeight.w700 : FontWeight.w500,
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

  Widget _destinationCard(OrderRecord order, bool isCollection) => _infoCard(
        title: isCollection ? 'Collection point' : 'Delivering to',
        children: [
          Text(
            isCollection ? _sellerAddress : order.address,
            style: const TextStyle(fontSize: 11, color: _ink),
          ),
          const SizedBox(height: 4),
          Text(
            isCollection
                ? 'Please show your order number when you arrive.'
                : 'Delivery method: Doorstep delivery',
            style: const TextStyle(fontSize: 10, color: _muted),
          ),
        ],
      );

  Widget _itemsCard(OrderRecord order) => _infoCard(
        title:
            'Your items · ${order.items.fold<int>(0, (sum, item) => sum + item.quantity)}',
        children: [
          ...order.items.map(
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
                'RM${order.total.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      );

  Widget _infoCard({required String title, required List<Widget> children}) =>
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