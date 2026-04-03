import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}


class _MapScreenState extends State<MapScreen> {
  late MapController _mapController;
  late LocationService _locationService;
  late ApiService _apiService;

  UserLocation? _currentLocation;
  List<Hotspot> _hotspots = [];
  List<Marker> _markers = [];
  List<CircleMarker> _circles = [];
  List<LatLng> _routePoints = [];
  bool _isLoading = true;

  LatLng? _startLocation;
  LatLng? _stopLocation;
  String _mode = 'select_start'; // 'select_start' or 'select_stop' or 'route'

  static const LatLng _defaultLocation = LatLng(37.7749, -122.4194); // San Francisco

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _locationService = LocationService();
    _apiService = ApiService();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    final location = await _locationService.getCurrentLocation();
    setState(() {
      _currentLocation = location;
    });
    _loadHotspots();
  }

  Future<void> _loadHotspots() async {
    final userLat = _currentLocation?.coordinates.latitude ?? _defaultLocation.latitude;
    final userLng = _currentLocation?.coordinates.longitude ?? _defaultLocation.longitude;

    final hotspots = await _apiService.getHotspots(
      latitude: userLat,
      longitude: userLng,
      radiusKm: 5,
    );

    if (mounted) {
      setState(() {
        _hotspots = hotspots;
        _updateMarkersAndCircles();
        _isLoading = false;
      });
    }
  }

  void _onMapTapped(LatLng location) {
    setState(() {
      if (_mode == 'select_start') {
        _startLocation = location;
        _mode = 'select_stop';
      } else if (_mode == 'select_stop') {
        _stopLocation = location;
        _mode = 'route';
      }
    });
    _updateMarkersAndCircles();
  }

  void _resetLocations() {
    setState(() {
      _startLocation = null;
      _stopLocation = null;
      _routePoints = [];
      _mode = 'select_start';
    });
    _updateMarkersAndCircles();
  }

  void _updateMarkersAndCircles() {
    final newMarkers = <Marker>[];
    final newCircles = <CircleMarker>[];

    // Add current location marker
    if (_currentLocation != null) {
      newMarkers.add(
        Marker(
          point: _currentLocation!.coordinates,
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => _showLocationInfo(
              'Your Location',
              _currentLocation!.coordinates,
            ),
            child: const Icon(
              Icons.location_on,
              color: Colors.blue,
              size: 40,
            ),
          ),
        ),
      );
    }

    // Add start location marker
    if (_startLocation != null) {
      newMarkers.add(
        Marker(
          point: _startLocation!,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.green,
            size: 40,
          ),
        ),
      );
    }

    // Add stop location marker
    if (_stopLocation != null) {
      newMarkers.add(
        Marker(
          point: _stopLocation!,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.red,
            size: 40,
          ),
        ),
      );
    }

    // Add hotspot markers and heatmap circles
    for (int i = 0; i < _hotspots.length; i++) {
      final hotspot = _hotspots[i];
      final color = _getRiskColor(hotspot.riskLevel);

      // Circle for heatmap visualization
      newCircles.add(
        CircleMarker(
          point: hotspot.location,
          radius: 600, // meters converted to approximate radius
          useRadiusInMeter: true,
          color: color.withOpacity(0.3),
          borderColor: color,
          borderStrokeWidth: 2,
        ),
      );

      // Marker for hotspot
      newMarkers.add(
        Marker(
          point: hotspot.location,
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => _showHotspotInfo(hotspot),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.warning,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      );
    }

    setState(() {
      _markers = newMarkers;
      _circles = newCircles;
    });
  }

  Color _getRiskColor(double riskLevel) {
    if (riskLevel < 0.33) {
      return Colors.green;
    } else if (riskLevel < 0.66) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  void _showLocationInfo(String title, LatLng location) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$title\nLat: ${location.latitude.toStringAsFixed(4)}\n'
          'Lng: ${location.longitude.toStringAsFixed(4)}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showHotspotInfo(Hotspot hotspot) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${hotspot.name}\nRisk: ${(hotspot.riskLevel * 100).toStringAsFixed(0)}%\n'
          'Incidents: ${hotspot.incidentCount}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _animateToLocation(LatLng location) {
    _mapController.move(location, 15);
  }

  Future<void> _calculateSafeRoute() async {
    if (_startLocation == null || _stopLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both start and stop locations')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Calculating Safe Route'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'From: ${_startLocation!.latitude.toStringAsFixed(4)}, '
              '${_startLocation!.longitude.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              'To: ${_stopLocation!.latitude.toStringAsFixed(4)}, '
              '${_stopLocation!.longitude.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );

    final route = await _apiService.getSafeRoute(
      startLat: _startLocation!.latitude,
      startLng: _startLocation!.longitude,
      endLat: _stopLocation!.latitude,
      endLng: _stopLocation!.longitude,
    );

    if (mounted) {
      Navigator.pop(context);

      if (route != null && route.routePoints.isNotEmpty) {
        setState(() {
          _routePoints = route.routePoints;
        });
      }

      if (route != null) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Safe Route Found'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Safety Score: ${(route.safetyScore * 100).toStringAsFixed(1)}%'),
                const SizedBox(height: 8),
                Text('Distance: ${route.distance.toStringAsFixed(2)} km'),
                const SizedBox(height: 8),
                Text('Estimated Time: ${route.estimatedTime.inMinutes} minutes'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Heatmap & Route Planner'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadHotspots,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Flutter Map with tap handler (rendered first, so it's at the bottom)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation?.coordinates ?? _defaultLocation,
              initialZoom: 14,
              onTap: (tapPosition, latLng) => _onMapTapped(latLng),
            ),
            children: [
              // OpenStreetMap Tile Layer
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.saferoute',
              ),
              // Circles for heatmap
              CircleLayer(circles: _circles),
              // Route Polyline
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: Colors.blueAccent,
                      strokeWidth: 6.0,
                    ),
                  ],
                ),
              // Markers
              MarkerLayer(markers: _markers),
            ],
          ),
          // Top overlay: instruction banner and search bar in a Column, always visible
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, left: 12, right: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: Colors.black.withOpacity(0.7),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(
                        _mode == 'select_start'
                            ? '📍 Tap map to set START location'
                            : _mode == 'select_stop'
                                ? '🎯 Tap map to set STOP location'
                                : '✅ Route ready! Tap calculate or reset',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(8),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search for a location...',
                          prefixIcon: Icon(Icons.search),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        ),
                        onSubmitted: (value) {
                          // TODO: Integrate geocoding and move map to searched location
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Search: ' + value)),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ...existing code...

          // Legend
          Positioned(
            bottom: 200,
            left: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Risk Levels',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    _buildLegendRow(Colors.green, 'Low'),
                    _buildLegendRow(Colors.orange, 'Med'),
                    _buildLegendRow(Colors.red, 'High'),
                  ],
                ),
              ),
            ),
          ),

          // Location info panel at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Start Location
                      Card(
                        color: Colors.green.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.location_on, color: Colors.green, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'START LOCATION',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (_startLocation != null)
                                Text(
                                  'Lat: ${_startLocation!.latitude.toStringAsFixed(4)}\n'
                                  'Lng: ${_startLocation!.longitude.toStringAsFixed(4)}',
                                  style: const TextStyle(fontSize: 12),
                                )
                              else
                                const Text(
                                  'Tap on map to select',
                                  style: TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Stop Location
                      Card(
                        color: Colors.red.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.location_on, color: Colors.red, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'STOP LOCATION',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (_stopLocation != null)
                                Text(
                                  'Lat: ${_stopLocation!.latitude.toStringAsFixed(4)}\n'
                                  'Lng: ${_stopLocation!.longitude.toStringAsFixed(4)}',
                                  style: const TextStyle(fontSize: 12),
                                )
                              else
                                const Text(
                                  'Tap on map to select',
                                  style: TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _resetLocations,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _startLocation != null && _stopLocation != null
                                  ? _calculateSafeRoute
                                  : null,
                              icon: const Icon(Icons.route),
                              label: const Text('Calculate Route'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Loading indicator
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
      floatingActionButton: _currentLocation != null
          ? FloatingActionButton(
              onPressed: () => _animateToLocation(_currentLocation!.coordinates),
              child: const Icon(Icons.my_location),
            )
          : null,
    );
  }

  Widget _buildLegendRow(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color.withOpacity(0.6),
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
