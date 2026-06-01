import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../core/network/dio_client.dart';
import '../core/constants/api_constants.dart';
import '../interceptor/storage/secure_storage.dart';

class BackgroundLocationService {
  static Timer? _timer;
  static bool _isRunning = false;
  static String? _currentUserToken;

  static void start() {
    // Stop any existing timer first
    _forceStop();

    _isRunning = true;

    // Get fresh token and store it
    _refreshToken();

    // Send first ping after 2 seconds (allow token to be ready)
    Future.delayed(const Duration(seconds: 2), () {
      if (_isRunning) {
        _sendLocationPing();
      }
    });

    // Schedule every 5 minutes
    _timer = Timer.periodic(const Duration(minutes: 5), (timer) {
      if (_isRunning) {
        _sendLocationPing();
      }
    });
  }

  static void stop() {
    _forceStop();
  }

  static void reset() {
    _forceStop();
    _currentUserToken = null;
  }

  static void _forceStop() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
    _isRunning = false;
  }

  static bool get isRunning => _isRunning;

  static Future<void> _refreshToken() async {
    final storage = SecureStorage();
    _currentUserToken = await storage.getToken();
  }

  static void _sendLocationPing() {
    _sendLocationPingAsync();
  }

  static Future<void> _sendLocationPingAsync() async {
    final storage = SecureStorage();

    // Always get fresh token on each ping
    final token = await storage.getToken();

    if (token == null || token.isEmpty) {
      _forceStop();
      return;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final dio = DioClient.instance;
      await dio.post(ApiConstants.locationPing, data: {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      // Silent fail
    }
  }
}