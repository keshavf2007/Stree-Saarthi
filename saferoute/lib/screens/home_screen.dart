import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import 'contacts_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _locationError;
  late LocationService _locationService;
  late ApiService _apiService;
  late MapController _mapController;
  late StreamSubscription<UserLocation> _locationSubscription;
  
  UserLocation? _currentLocation;
  List<Hotspot> _hotspots = [];
  List<Marker> _mapMarkers = [];
  
  // Safe Route Selection State
  String _routeMode = 'none'; // 'none', 'select_start', 'select_stop'
  LatLng? _routeStart;
  LatLng? _routeEnd;
  SafeRoute? _currentRoute;

  @override
  void initState() {
    super.initState();
    _locationService = LocationService();
    _apiService = ApiService();
    _mapController = MapController();
    _initializeLocationStream();
  }

  @override
  void dispose() {
    _locationSubscription.cancel();
    super.dispose();
  }

  Future<void> _initializeLocationStream() async {
    try {
      final hasPermission = await _locationService.requestLocationPermission();
      if (hasPermission) {
        // Get initial location first
        final initialLocation = await _locationService.getCurrentLocation();
        if (mounted && initialLocation != null) {
          setState(() {
            _currentLocation = initialLocation;
            _locationError = null;
          });
          _mapController.move(initialLocation.coordinates, 14);
          _loadHotspots();
        }

        // Listen to location updates in real-time
        _locationSubscription = _locationService.getLocationStream().listen(
          (UserLocation location) {
            if (mounted) {
              setState(() {
                _currentLocation = location;
                _locationError = null;
              });
              _updateMapMarkers();
            }
          },
          onError: (error) {
            if (mounted) {
              setState(() {
                _locationError = 'Live location error: $error';
              });
            }
          },
        );
      } else {
        if (mounted) {
          setState(() {
            _locationError = 'Location permission denied. Please enable it in settings.';
          });
          _showPermissionDialog();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = 'Error getting location: $e';
        });
      }
    }
  }

  Future<void> _loadHotspots() async {
    if (_currentLocation == null) return;
    
    final hotspots = await _apiService.getHotspots(
      latitude: _currentLocation!.coordinates.latitude,
      longitude: _currentLocation!.coordinates.longitude,
      radiusKm: 3,
    );

    if (mounted) {
      setState(() {
        _hotspots = hotspots;
        _updateMapMarkers();
      });
    }
  }

  void _updateMapMarkers() {
    final markers = <Marker>[];

    // Add current location marker
    if (_currentLocation != null) {
      markers.add(
        Marker(
          point: _currentLocation!.coordinates,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.blue,
            size: 40,
          ),
        ),
      );
    }

    // Add route start marker
    if (_routeStart != null) {
      markers.add(
        Marker(
          point: _routeStart!,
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

    // Add route end marker
    if (_routeEnd != null) {
      markers.add(
        Marker(
          point: _routeEnd!,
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

    // Add hotspot markers
    for (int i = 0; i < _hotspots.length; i++) {
      final hotspot = _hotspots[i];
      final color = _getRiskColor(hotspot.riskLevel);

      markers.add(
        Marker(
          point: hotspot.location,
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => _showHotspotDetails(hotspot),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.warning,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      );
    }

    setState(() {
      _mapMarkers = markers;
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

  String _getRouteStatusText() {
    switch (_routeMode) {
      case 'select_start':
        return '📍 Tap map to select start point';
      case 'select_stop':
        return '📍 Tap map to select destination';
      case 'calculating':
        return '⏳ Calculating safe route...';
      case 'done':
        return '✓ Route calculated! Tap Close to clear.';
      default:
        return '';
    }
  }

  void _showHotspotDetails(Hotspot hotspot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(hotspot.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hotspot.description),
            const SizedBox(height: 12),
            Text('Risk Level: ${(hotspot.riskLevel * 100).toStringAsFixed(0)}%'),
            Text('Incidents: ${hotspot.incidentCount}'),
            Text('Last Updated: ${hotspot.lastUpdated.toString().split('.')[0]}'),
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

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission'),
        content: const Text('This app needs location access to provide safety features.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _initializeLocationStream();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stree सारथी'),
        backgroundColor: const Color.fromARGB(255, 31, 81, 254),
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation?.coordinates ?? const LatLng(37.7749, -122.4194),
              initialZoom: 14,
              onTap: _routeMode == 'none' ? null : (tapPosition, latLng) => _onMapTapped(latLng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.saferoute',
              ),
              MarkerLayer(markers: _mapMarkers),
            ],
          ),
          // Overlayed action buttons
          Positioned(
            right: 16,
            top: 100,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Emergency Button
                FloatingActionButton.extended(
                  heroTag: 'emergency',
                  onPressed: () => Navigator.pushNamed(context, '/emergency'),
                  icon: const Icon(Icons.warning_rounded, color: Colors.white),
                  label: const Text('Emergency'),
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                // Analytics Button
                FloatingActionButton.extended(
                  heroTag: 'analytics',
                  onPressed: () => Navigator.pushNamed(context, '/analytics'),
                  icon: const Icon(Icons.analytics_rounded, color: Colors.white),
                  label: const Text('Analytics'),
                  backgroundColor: Colors.cyan,
                  foregroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                // Safe Route Button
                FloatingActionButton.extended(
                  heroTag: 'saferoute',
                  onPressed: () => _showSafeRouteDialog(),
                  icon: Icon(
                    _routeMode == 'none' ? Icons.directions_rounded : Icons.close,
                    color: Colors.white,
                  ),
                  label: Text(_routeMode == 'none' ? 'Safe Route' : 'Cancel'),
                  backgroundColor: _routeMode == 'none' ? Colors.green : Colors.orange,
                  foregroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                // Settings Button
                FloatingActionButton.extended(
                  heroTag: 'settings',
                  onPressed: () => _showSettingsBottomSheet(),
                  icon: const Icon(Icons.settings_rounded, color: Colors.white),
                  label: const Text('Settings'),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ],
            ),
          ),
          // Status overlay
          if (_locationError != null || _routeMode != 'none')
            Positioned(
              left: 16,
              right: 16,
              top: 24,
              child: Material(
                color: _locationError != null ? Colors.red.withOpacity(0.9) : Colors.blue.withOpacity(0.9),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        _locationError != null ? Icons.error : Icons.info,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _locationError ?? _getRouteStatusText(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }



  void _onMapTapped(LatLng location) {
    if (_routeMode == 'select_start') {
      setState(() {
        _routeStart = location;
        _routeMode = 'select_stop';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Start point selected. Tap map to select end point.'),
          duration: Duration(seconds: 2),
        ),
      );
    } else if (_routeMode == 'select_stop') {
      setState(() {
        _routeEnd = location;
        _routeMode = 'calculating';
      });
      _calculateSafeRoute();
    }
    _updateMapMarkers();
  }

  Future<void> _calculateSafeRoute() async {
    if (_routeStart == null || _routeEnd == null) return;

    try {
      final route = await _apiService.getOSRMRoute(
        startLat: _routeStart!.latitude,
        startLng: _routeStart!.longitude,
        endLat: _routeEnd!.latitude,
        endLng: _routeEnd!.longitude,
      );

      if (mounted) {
        setState(() {
          _currentRoute = route;
          _routeMode = 'done';
        });
        _updateMapMarkers();
        _showRouteResultDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _routeMode = 'none';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error calculating route: $e')),
        );
      }
    }
  }

  void _showRouteResultDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Safe Route Calculated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Distance: ${_currentRoute?.distance}km'),
            Text('Time: ${_currentRoute?.estimatedTime.inMinutes ?? 0}min'),
            Text('Safety Score: ${((_currentRoute?.safetyScore ?? 0) * 100).toStringAsFixed(0)}%'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetRoute();
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _resetRoute() {
    setState(() {
      _routeMode = 'none';
      _routeStart = null;
      _routeEnd = null;
      _currentRoute = null;
    });
    _updateMapMarkers();
  }

  void _showSafeRouteDialog() {
    if (_routeMode == 'none') {
      if (_currentLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Current location not available. Please enable location.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      
      setState(() {
        _routeStart = _currentLocation!.coordinates;
        _routeMode = 'select_stop';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📍 Start point: Current location. Tap map to select destination.'),
          duration: Duration(seconds: 2),
        ),
      );
      _updateMapMarkers();
    } else {
      _resetRoute();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Route selection cancelled'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _showSettingsBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone),
              title: const Text('Emergency Contacts'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ContactsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Notifications'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip),
              title: const Text('Privacy'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('About'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
