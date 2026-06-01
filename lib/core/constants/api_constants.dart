class ApiConstants {
  ApiConstants._();

  // ── Base ──────────────────────────────────────────────────────────────────
  // Use 10.0.2.2 for Android emulator, replace with LAN IP for physical device
  static const String baseUrl = 'http://192.168.1.7:8000/api';

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String refresh = '/auth/refresh';


  // ── Profile ───────────────────────────────────────────────────────────────
  static const String profile = '/profile';
  static const String changePassword = '/profile/change-password';
  static const String updatePhoto = '/profile/photo';

  // ── Employee (self) ───────────────────────────────────────────────────────
  static const String checkIn = '/attendance/checkin';
  static const String checkOut = '/attendance/checkout';
  static const String myAttendance = '/attendance/my';
  static const String mySalary = '/salary/my';
  static const String locationPing = '/location/ping';

  // ── Admin ─────────────────────────────────────────────────────────────────
  static const String adminEmployees = '/admin/employees';
  static String adminEmployee(int id) => '/admin/employees/$id';

  static const String adminAttendance = '/admin/attendance';

  static const String adminSalaries = '/admin/salaries';
  static String adminMarkPaid(int id) => '/admin/salaries/$id/pay';

  static const String adminLiveLocations = '/admin/locations/live';

  // ── Storage (photo serving) ───────────────────────────────────────────────
  // Laravel serves profile photos via the public disk symlink
  static String photoUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    // Strip leading slash if present
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return '${baseUrl.replaceAll('/api', '')}/storage/$clean';
  }
}