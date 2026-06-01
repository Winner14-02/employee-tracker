import 'package:geolocator/geolocator.dart';
import '../core/network/dio_client.dart';
import '../core/constants/api_constants.dart';
import 'background_location_service.dart';
import '../models/location_model.dart';

class LocationService {
  static final _dio = DioClient.instance;

  static Future<bool> requestPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  static Future<Position> getCurrentPosition() async {
    final hasPermission = await requestPermission();
    if (!hasPermission) {
      throw Exception('Location permission not granted.');
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  static Future<void> sendPing(double lat, double lng) async {
    try {
      await _dio.post(ApiConstants.locationPing, data: {
        'latitude': lat,
        'longitude': lng,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  static void startBackgroundPing() {
    BackgroundLocationService.start();
  }

  static void stopBackgroundPing() {
    BackgroundLocationService.stop();
  }

  static void resetBackgroundPing() {
    BackgroundLocationService.reset();
  }

  static Future<List<LocationModel>> getLiveLocations() async {
    final res = await _dio.get(ApiConstants.adminLiveLocations);
    final list = res.data is List
        ? res.data as List
        : (res.data['data'] as List? ?? []);
    return list
        .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}