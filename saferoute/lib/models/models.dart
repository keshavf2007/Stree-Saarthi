import 'package:latlong2/latlong.dart';

class Hotspot {
  final String id;
  final LatLng location;
  final String name;
  final String description;
  final int incidentCount;
  final DateTime lastUpdated;
  final double riskLevel; // 0.0 to 1.0

  Hotspot({
    required this.id,
    required this.location,
    required this.name,
    required this.description,
    required this.incidentCount,
    required this.lastUpdated,
    required this.riskLevel,
  });

  factory Hotspot.fromJson(Map<String, dynamic> json) {
    return Hotspot(
      id: json['id'] as String,
      location: LatLng(
        json['latitude'] as double,
        json['longitude'] as double,
      ),
      name: json['name'] as String,
      description: json['description'] as String,
      incidentCount: json['incident_count'] as int,
      lastUpdated: DateTime.parse(json['last_updated'] as String),
      riskLevel: (json['risk_level'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'latitude': location.latitude,
    'longitude': location.longitude,
    'name': name,
    'description': description,
    'incident_count': incidentCount,
    'last_updated': lastUpdated.toIso8601String(),
    'risk_level': riskLevel,
  };
}

class SafeRoute {
  final String id;
  final LatLng startLocation;
  final LatLng endLocation;
  final List<LatLng> routePoints;
  final double safetyScore;
  final double distance;
  final Duration estimatedTime;

  SafeRoute({
    required this.id,
    required this.startLocation,
    required this.endLocation,
    required this.routePoints,
    required this.safetyScore,
    required this.distance,
    required this.estimatedTime,
  });

  factory SafeRoute.fromJson(Map<String, dynamic> json) {
    final routes = (json['route_points'] as List)
        .map((point) => LatLng(point['latitude'] as double, point['longitude'] as double))
        .toList();

    return SafeRoute(
      id: json['id'] as String,
      startLocation: LatLng(
        json['start_latitude'] as double,
        json['start_longitude'] as double,
      ),
      endLocation: LatLng(
        json['end_latitude'] as double,
        json['end_longitude'] as double,
      ),
      routePoints: routes,
      safetyScore: (json['safety_score'] as num).toDouble(),
      distance: (json['distance'] as num).toDouble(),
      estimatedTime: Duration(minutes: json['estimated_minutes'] as int),
    );
  }
}

class UserLocation {
  final LatLng coordinates;
  final DateTime timestamp;
  final double accuracy;

  UserLocation({
    required this.coordinates,
    required this.timestamp,
    required this.accuracy,
  });
}

class EmergencyContact {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String? relation;
  final String createdAt;

  EmergencyContact({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    this.relation,
    required this.createdAt,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      relation: json['relation'] as String?,
      createdAt: json['created_at'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'phone': phone,
    'relation': relation,
    'created_at': createdAt,
  };
}
