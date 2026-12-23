import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../../../widgets/kerepekhub_app_bar.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _initialLocation = LatLng(1.5585742, 110.3440170);
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  LatLng? _selectedLocation;
  String? _selectedAddress;
  bool _isLoadingAddress = false;
  bool _isLocating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _isLoadingAddress = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '1',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'KerepekHub/1.0 (delivery location picker)',
        'Accept-Language': 'en',
      });
      if (response.statusCode != 200) throw Exception('Search failed');
      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No matching address found.')),
        );
        return;
      }
      final first = list.first as Map<String, dynamic>;
      final point = LatLng(
        double.parse(first['lat'].toString()),
        double.parse(first['lon'].toString()),
      );
      _mapController.move(point, 16);
      setState(() {
        _selectedLocation = point;
        _selectedAddress = first['display_name']?.toString();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to search address.')),
      );
    } finally {
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  Future<void> _locateMe() async {
    setState(() => _isLocating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Please enable GPS / location services.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied.');
      }
      final pos = await Geolocator.getCurrentPosition();
      final point = LatLng(pos.latitude, pos.longitude);
      _mapController.move(point, 16);
      setState(() => _selectedLocation = point);
      await _getAddress(point);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _getAddress(LatLng location) async {
    setState(() {
      _isLoadingAddress = true;
      _selectedAddress = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': location.latitude.toString(),
        'lon': location.longitude.toString(),
        'addressdetails': '1',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'KerepekHub/1.0 (delivery location picker)',
        'Accept-Language': 'en',
      });
      if (response.statusCode != 200) throw Exception('Lookup failed');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final addressData = data['address'] as Map<String, dynamic>? ?? {};
      final parts = <String?>[
        data['name'] as String?,
        addressData['road'] as String?,
        addressData['neighbourhood'] as String?,
        addressData['suburb'] as String?,
        addressData['city'] as String? ??
            addressData['town'] as String? ??
            addressData['village'] as String?,
        addressData['postcode'] as String?,
        addressData['state'] as String?,
      ];
      final address = parts
          .whereType<String>()
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toSet()
          .join(', ');
      if (!mounted) return;
      setState(() {
        _selectedAddress = address.isEmpty
            ? 'Address not found. Please enter it manually.'
            : address;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selectedAddress =
            'Unable to retrieve address. Please enter it manually.';
      });
    } finally {
      if (mounted) setState(() => _isLoadingAddress = false);
    }
  }

  void _confirmLocation() {
    if (_selectedLocation == null || _isLoadingAddress || _selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pin a valid location on the map.')),
      );
      return;
    }
    Navigator.pop(context, (
      location: _selectedLocation!,
      address: _selectedAddress!,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const KerepekHubAppBar(screenName: 'Delivery Location'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchAddress(),
                    decoration: InputDecoration(
                      hintText: 'Search address or place...',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Search',
                  onPressed: _searchAddress,
                  icon: const Icon(Icons.arrow_forward),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  tooltip: 'Locate me',
                  onPressed: _isLocating ? null : _locateMe,
                  icon: _isLocating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _initialLocation,
                initialZoom: 14,
                onTap: (_, point) {
                  setState(() {
                    _selectedLocation = point;
                    _selectedAddress = null;
                  });
                  _getAddress(point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.kerepekhub.app',
                ),
                if (_selectedLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation!,
                        width: 50,
                        height: 50,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 42,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_selectedLocation != null) ...[
                  if (_isLoadingAddress)
                    const LinearProgressIndicator()
                  else
                    Text(
                      _selectedAddress ?? 'Looking up address...',
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'Lat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                    'Lng: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _confirmLocation,
                  child: const Text('Confirm Location'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}