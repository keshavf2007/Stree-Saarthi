import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  LocationService._internal();

  Future<bool> requestLocationPermission() async {
    final status = await Geolocator.requestPermission();
    return status == LocationPermission.always ||
        status == LocationPermission.whileInUse;
  }

  Future<bool> checkLocationPermission() async {
    final status = await Geolocator.checkPermission();
    return status == LocationPermission.always ||
        status == LocationPermission.whileInUse;
  }

  Future<UserLocation?> getCurrentLocation() async {
    try {
      final hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition();

      return UserLocation(
        coordinates: LatLng(position.latitude, position.longitude),
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
      );
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }

  Stream<UserLocation> getLocationStream() async* {
    try {
      final hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        return;
      }

      final positionStream = Geolocator.getPositionStream();

      await for (final position in positionStream) {
        yield UserLocation(
          coordinates: LatLng(position.latitude, position.longitude),
          timestamp: DateTime.now(),
          accuracy: position.accuracy,
        );
      }
    } catch (e) {
      print('Error in location stream: $e');
    }
  }

  Future<double> getDistanceBetween(LatLng start, LatLng end) async {
    return Geolocator.distanceBetween(
      start.latitude,
      start.longitude,
      end.latitude,
      end.longitude,
    );
  }
}
