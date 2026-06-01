import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/dio_client.dart';
import '../core/constants/api_constants.dart';
import '../models/attendance_model.dart';

class AttendanceService {
  static final Dio _dio = DioClient().dio;

  static Future<List<AttendanceModel>> getMyAttendance() async {
    // FIX: was ApiConstants.attendance (doesn't exist) → ApiConstants.myAttendance
    final response = await _dio.get(ApiConstants.myAttendance);
    final List data = response.data is List
        ? response.data
        : (response.data['data'] ?? []);
    return data.map((e) => AttendanceModel.fromJson(e)).toList();
  }

  static Future<void> checkIn({
    required File   photo,
    required double lat,
    required double lng,
  }) async {
    final formData = FormData.fromMap({
      'photo':     await MultipartFile.fromFile(photo.path, filename: 'checkin.jpg'),
      'latitude':  lat,
      'longitude': lng,
    });
    await _dio.post(ApiConstants.checkIn, data: formData);
  }

  static Future<void> checkOut() async {
    await _dio.post(ApiConstants.checkOut);
  }

  static Future<List<AttendanceModel>> getAllAttendance({
    String? employeeName,
    String? date,
  }) async {
    final response = await _dio.get(
      ApiConstants.adminAttendance,
      queryParameters: {
        if (employeeName != null && employeeName.isNotEmpty) 'name': employeeName,
        if (date != null && date.isNotEmpty)                 'date': date,
      },
    );
    final List data = response.data is List
        ? response.data
        : (response.data['data'] ?? []);
    return data.map((e) => AttendanceModel.fromJson(e)).toList();
  }
}