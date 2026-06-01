import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_theme.dart';
import '../../services/attendance_service.dart';
import '../../services/location_service.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final _picker = ImagePicker();

  File? _photo;
  Position? _position;
  String? _placeName;
  bool _loadingGps = false;
  bool _loadingAction = false;
  String? _lastCheckIn;
  bool _checkedOut = false;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  Future<void> _takeSelfie() async {
    try {
      final XFile? xFile = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 80,
      );
      if (xFile != null) setState(() => _photo = File(xFile.path));
    } catch (e) {
      _showError('Camera error: ${e.toString()}');
    }
  }

  Future<void> _getLocation() async {
    setState(() => _loadingGps = true);
    try {
      final pos = await LocationService.getCurrentPosition();
      setState(() => _position = pos);

      try {
        final placemarks = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = [
            p.street,
            p.subLocality,
            p.locality,
          ].where((s) => s != null && s.isNotEmpty).toList();
          setState(() => _placeName = parts.join(', '));
        }
      } catch (_) {
        setState(() => _placeName = null);
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _loadingGps = false);
    }
  }

  Future<void> _checkIn() async {
    if (_photo == null) {
      _showError('Please take a selfie first.');
      return;
    }
    if (_position == null) {
      _showError('Please detect your location first.');
      return;
    }
    setState(() => _loadingAction = true);
    try {
      await AttendanceService.checkIn(
        photo: _photo!,
        lat: _position!.latitude,
        lng: _position!.longitude,
      );
      final now = TimeOfDay.now().format(context);
      setState(() {
        _lastCheckIn = now;
        _checkedOut = false;
      });

      // Reset and start tracking for the current user
      LocationService.resetBackgroundPing();
      await Future.delayed(const Duration(milliseconds: 500));
      LocationService.startBackgroundPing();

      _showSuccess('Checked in at $now');
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] as String?;
      if (msg == 'Already checked in today') {
        setState(() => _lastCheckIn = 'earlier today');
        _showError('You already checked in today.');
      } else {
        _showError(msg ?? 'Check-in failed. Please try again.');
      }
    } catch (e) {
      _showError('Check-in failed. Please try again.');
    } finally {
      setState(() => _loadingAction = false);
    }
  }

  Future<void> _checkOut() async {
    setState(() => _loadingAction = true);
    try {
      await AttendanceService.checkOut();
      LocationService.stopBackgroundPing();
      LocationService.resetBackgroundPing();
      setState(() => _checkedOut = true);
      _showSuccess('Checked out successfully.');
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] as String?;
      _showError(msg ?? 'Check-out failed. Please try again.');
    } catch (e) {
      _showError('Check-out failed. Please try again.');
    } finally {
      setState(() => _loadingAction = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.red,
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.teal,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: const Text('Check In',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 20)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(_formatDate(),
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        child: Column(
          children: [
            GestureDetector(
              onTap: _loadingAction ? null : _takeSelfie,
              child: Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _photo != null
                        ? AppTheme.primary
                        : AppTheme.textSecondary.withValues(alpha: 0.2),
                    width: _photo != null ? 2 : 1,
                  ),
                ),
                child: _photo != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.file(_photo!, fit: BoxFit.cover),
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.camera_alt_outlined,
                          color: AppTheme.textSecondary.withValues(alpha: 0.6),
                          size: 36),
                    ),
                    const SizedBox(height: 12),
                    const Text('Tap to take selfie',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (_position != null
                          ? AppTheme.teal
                          : AppTheme.textSecondary)
                          .withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.location_on,
                        color: _position != null
                            ? AppTheme.teal
                            : AppTheme.textSecondary,
                        size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _position != null
                              ? 'Location detected'
                              : 'Location not set',
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500),
                        ),
                        Text(
                          _position != null
                              ? _placeName ??
                              '${_position!.latitude.toStringAsFixed(4)}, '
                                  '${_position!.longitude.toStringAsFixed(4)}'
                              : 'Tap Detect to fetch GPS',
                          style: const TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (_loadingGps)
                    const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.teal))
                  else
                    _position != null
                        ? GestureDetector(
                      onTap: _getLocation,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                            color: AppTheme.teal, shape: BoxShape.circle),
                      ),
                    )
                        : TextButton(
                      onPressed: _getLocation,
                      child: const Text('Detect',
                          style: TextStyle(color: AppTheme.teal)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: (_loadingAction || _lastCheckIn != null)
                          ? null
                          : _checkIn,
                      icon: _loadingAction
                          ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.login, size: 18),
                      label: const Text('Check In',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        AppTheme.primary.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: (_loadingAction ||
                          _lastCheckIn == null ||
                          _checkedOut)
                          ? null
                          : _checkOut,
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Check Out',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.red,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        AppTheme.red.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_lastCheckIn != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.teal.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time,
                        color: AppTheme.teal, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _checkedOut
                          ? 'Checked out for today'
                          : 'Checked in at $_lastCheckIn',
                      style: const TextStyle(
                          color: AppTheme.teal,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }
}