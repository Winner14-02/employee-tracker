import 'package:dio/dio.dart';
import '../core/network/dio_client.dart';
import '../core/constants/api_constants.dart';
import '../models/salary_model.dart';

class SalaryService {
  static final Dio _dio = DioClient().dio;

  // ── Employee ───────────────────────────────────────────────────────────────

  static Future<List<SalaryModel>> getMySalaries() async {
    final response = await _dio.get(ApiConstants.mySalary);
    final List data = response.data is List
        ? response.data
        : (response.data['data'] ?? []);
    return data.map((e) => SalaryModel.fromJson(e)).toList();
  }

  // ── Admin ──────────────────────────────────────────────────────────────────

  static Future<List<SalaryModel>> getAllSalaries({String? month}) async {
    final response = await _dio.get(
      ApiConstants.adminSalaries,
      queryParameters: {
        if (month != null && month.isNotEmpty) 'month': month,
      },
    );
    final List data = response.data is List
        ? response.data
        : (response.data['data'] ?? []);
    return data.map((e) => SalaryModel.fromJson(e)).toList();
  }

  static Future<SalaryModel> createOrUpdate({
    required int    employeeId,
    required String month,
    required double baseSalary,
    double allowances = 0,
    double deductions = 0,
  }) async {
    final response = await _dio.post(ApiConstants.adminSalaries, data: {
      'employee_id': employeeId,
      'month':       month,
      'base_salary': baseSalary,
      'allowances':  allowances,
      'deductions':  deductions,
    });
    return SalaryModel.fromJson(response.data);
  }

  static Future<SalaryModel> markPaid(int salaryId) async {
    final response = await _dio.patch(ApiConstants.adminMarkPaid(salaryId));
    return SalaryModel.fromJson(response.data);
  }
}