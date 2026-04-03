import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:latlong2/latlong.dart';
import '../models/models.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  // Backend URL - uses appropriate address based on platform
  // For Android Emulator: 10.0.2.2:8000
  // For physical device/iOS: Your PC's IP (10.32.132.18)
  static String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api';  // Android emulator special alias
    } else {
      return 'http://10.32.132.18:8000/api';  // Your PC's IP for device/iOS
    }
  }

  Future<List<Hotspot>> getHotspots({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/hotspots?'
          'latitude=$latitude&'
          'longitude=$longitude&'
          'radius=$radiusKm',
        ),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body) as List;
        return data.map((json) => Hotspot.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw Exception('Failed to load hotspots: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching hotspots: $e');
      // Return mock data for development
      return _getMockHotspots();
    }
  }

  Future<SafeRoute?> getSafeRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/safe-routes'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'start_latitude': startLat,
          'start_longitude': startLng,
          'end_latitude': endLat,
          'end_longitude': endLng,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return SafeRoute.fromJson(json.decode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Failed to calculate safe route: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting safe route: $e');
      return null;
    }
  }

  Future<bool> reportIncident({
    required double latitude,
    required double longitude,
    required String incidentType,
    required String description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/incidents/report'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'latitude': latitude,
          'longitude': longitude,
          'incident_type': incidentType,
          'description': description,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error reporting incident: $e');
      return false;
    }
  }

  // ==================== EMERGENCY CONTACTS ====================

  Future<EmergencyContact?> addEmergencyContact({
    required String userId,
    required String name,
    required String phone,
    required String relation,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/emergency-contacts'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'user_id': userId,
          'name': name,
          'phone': phone,
          'relation': relation,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return EmergencyContact.fromJson(json.decode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Failed to add emergency contact: ${response.statusCode}');
      }
    } catch (e) {
      print('Error adding emergency contact: $e');
      return null;
    }
  }

  Future<List<EmergencyContact>> getEmergencyContacts({
    required String userId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/emergency-contacts?user_id=$userId'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body) as List;
        return data.map((json) => EmergencyContact.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw Exception('Failed to load emergency contacts: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching emergency contacts: $e');
      return [];
    }
  }

  Future<bool> deleteEmergencyContact({required String contactId}) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/emergency-contacts/$contactId'),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting emergency contact: $e');
      return false;
    }
  }

  // ==================== ML RISK ASSESSMENT ====================

  Future<Map<String, dynamic>?> getRiskAssessment({
    required double latitude,
    required double longitude,
    int? hour,
    int? dayOfWeek,
  }) async {
    try {
      String query = '$baseUrl/risk-assessment?'
        'latitude=$latitude&'
        'longitude=$longitude';
      
      if (hour != null) query += '&hour=$hour';
      if (dayOfWeek != null) query += '&day_of_week=$dayOfWeek';

      final response = await http.get(
        Uri.parse(query),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to get risk assessment: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting risk assessment: $e');
      return null;
    }
  }

  // ==================== GOOGLE PLACES GEOCODING ====================

  Future<List<Map<String, dynamic>>> searchLocations(String query) async {
    try {
      // Using OpenStreetMap Nominatim API (free, no API key needed)
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search'
          '?q=$query&limit=5&format=json'
        ),
        headers: {'User-Agent': 'SafeRoute/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body) as List;
        return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error searching locations: $e');
      return [];
    }
  }

  // Reverse geocoding: get address from coordinates
  Future<String?> getAddressFromCoordinates({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse'
          '?format=json&lat=$latitude&lon=$longitude'
        ),
        headers: {'User-Agent': 'SafeRoute/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return data['address']?['road'] ?? data['display_name']?.toString() ?? 'Unknown Location';
      } else {
        return null;
      }
    } catch (e) {
      print('Error getting address: $e');
      return null;
    }
  }

  // ==================== OSRM ROUTING ====================
  /// Get route using OSRM (Open Source Routing Machine)
  /// OSRM provides free routing service with real-world road network
  Future<SafeRoute?> getOSRMRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) async {
    try {
      // OSRM expects coordinates in lng,lat order (reversed!)
      final osrmUrl = 
        'https://router.project-osrm.org/route/v1/driving/'
        '$startLng,$startLat;$endLng,$endLat'
        '?overview=full&geometries=geojson&steps=true';

      final response = await http.get(
        Uri.parse(osrmUrl),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        
        if (data['code'] == 'Ok' && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0] as Map<String, dynamic>;
          
          // Extract route geometry
          final geometry = route['geometry'] as Map<String, dynamic>;
          final coordinates = geometry['coordinates'] as List;
          
          final routePoints = coordinates
            .map((coord) => LatLng(
              (coord[1] as num).toDouble(),
              (coord[0] as num).toDouble(),
            ))
            .toList();

          // Duration is in seconds
          final durationSeconds = (route['duration'] as num).toInt();
          final distanceMeters = (route['distance'] as num).toInt();
          final distanceKm = distanceMeters / 1000.0;

          // Calculate safety score based on route length and hotspots
          final safetyScore = _calculateSafetyScore(distanceKm: distanceKm);

          return SafeRoute(
            id: '${startLat}_${startLng}_${endLat}_${endLng}',
            startLocation: LatLng(startLat, startLng),
            endLocation: LatLng(endLat, endLng),
            routePoints: routePoints,
            safetyScore: safetyScore,
            distance: distanceKm,
            estimatedTime: Duration(seconds: durationSeconds),
          );
        } else {
          throw Exception('OSRM route not found');
        }
      } else {
        throw Exception('OSRM error: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting OSRM route: $e');
      // Fallback to backend route
      return await getSafeRoute(
        startLat: startLat,
        startLng: startLng,
        endLat: endLat,
        endLng: endLng,
      );
    }
  }

  /// Calculate safety score for a route
  double _calculateSafetyScore({required double distanceKm}) {
    // Simple formula: shorter routes are safer
    // Adjust based on your requirements
    if (distanceKm < 1) return 0.9;
    if (distanceKm < 5) return 0.8;
    if (distanceKm < 10) return 0.7;
    return 0.6;
  }

  // Mock data for development
  List<Hotspot> _getMockHotspots() {
    return [
      Hotspot(
        id: '1',
        location: const LatLng(37.7749, -122.4194),
        name: 'Downtown District',
        description: 'Moderate risk area',
        incidentCount: 12,
        lastUpdated: DateTime.now().subtract(const Duration(hours: 2)),
        riskLevel: 0.6,
      ),
      Hotspot(
        id: '2',
        location: const LatLng(37.7849, -122.4294),
        name: 'Market Square',
        description: 'High risk area',
        incidentCount: 25,
        lastUpdated: DateTime.now().subtract(const Duration(hours: 1)),
        riskLevel: 0.85,
      ),
      Hotspot(
        id: '3',
        location: const LatLng(37.7649, -122.4094),
        name: 'Park Zone',
        description: 'Low risk area',
        incidentCount: 3,
        lastUpdated: DateTime.now().subtract(const Duration(days: 1)),
        riskLevel: 0.2,
      ),
    ];
  }
}
