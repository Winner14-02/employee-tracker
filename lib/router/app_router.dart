import 'package:flutter/material.dart';
import '../features/auth/login_screen.dart';
import '../features/employee/employee_shell.dart';
import '../features/admin/admin_shell.dart';
import '../interceptor/storage/secure_storage.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';

class AppRouter {
  static void navigateAfterLogin(BuildContext context, String role) {
    final Widget destination =
    role == 'admin' ? const AdminShell() : const EmployeeShell();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
          (route) => false,
    );
  }

  static Future<void> logout(BuildContext context) async {
    // Force stop all location tracking
    LocationService.stopBackgroundPing();
    LocationService.resetBackgroundPing();

    final authService = AuthService();
    try {
      await authService.logout();
    } catch (_) {
      final storage = SecureStorage();
      await storage.clearAll();
    }
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }
}