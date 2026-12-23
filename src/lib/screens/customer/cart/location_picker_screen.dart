import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _initialLocation = LatLng(1.5585742, 110.3440170);

  LatLng? _selectedLocation;
  String? _selectedAddress;
  bool _isLoadingAddress = false;

  Future<void> _getAddress(LatLng location) async {
    setState(() {
      _isLoadingAddress = true;
      _selectedAddress = null;
    });

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        {
          'format': 'jsonv2',
          'lat': location.latitude.toString(),
          'lon': location.longitude.toString(),
          'addressdetails': '1',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'KerepekHub/1.0 (delivery location picker)',
          'Accept-Language': 'en',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Address service returned ${response.statusCode}');
      }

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
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toSet()
          .join(', ');

      if (!mounted) return;

      setState(() {
        _selectedAddress = address.isEmpty
            ? 'Address not found. Please enter it manually.'
            : address;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _selectedAddress =
            'Unable to retrieve address. Please enter it manually.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAddress = false;
        });
      }
    }
  }

  void _confirmLocation() {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a location on the map.'),
        ),
      );
      return;
    }

    if (_isLoadingAddress || _selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for the address lookup to finish.'),
        ),
      );
      return;
    }

    if (_selectedAddress!.startsWith('Unable to retrieve') ||
        _selectedAddress!.startsWith('Address not found')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Address lookup failed. Please tap another location or try again.',
          ),
        ),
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
      appBar: AppBar(
        title: const Text('Select Delivery Location'),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Tap the map to pin your delivery location.',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _initialLocation,
                initialZoom: 14,
                onTap: (tapPosition, point) {
                  setState(() {
                    _selectedLocation = point;
                    _selectedAddress = null;
                  });
                  _getAddress(point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
                  const SizedBox(height: 8),
                  Text(
                    'Latitude: ${_selectedLocation!.latitude.toStringAsFixed(6)}\n'
                    'Longitude: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                    textAlign: TextAlign.center,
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
