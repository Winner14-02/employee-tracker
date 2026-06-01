import 'package:flutter/material.dart';
import '../../core/constants/app_theme.dart';
import '../../core/network/dio_client.dart';
import '../../core/constants/api_constants.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loading = true;
  int _present = 0;
  int _absent = 0;
  int _late = 0;
  int _total = 0;
  int _pendingPayroll = 0;
  int _paidPayroll = 0;
  int _activeLocations = 0;
  String _lastUpdated = '';

  List<dynamic> _presentEmployees = [];
  List<dynamic> _absentEmployees = [];
  List<dynamic> _lateEmployees = [];
  List<dynamic> _allEmployees = [];
  List<dynamic> _pendingSalaries = [];
  List<dynamic> _activeLocationEmployees = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final dio = DioClient().dio;
      final today = DateTime.now().toIso8601String().substring(0, 10);

      final attRes = await dio.get(
        ApiConstants.adminAttendance,
        queryParameters: {'date': today},
      );
      final empRes = await dio.get(ApiConstants.adminEmployees);
      final salRes = await dio.get(ApiConstants.adminSalaries);
      final locRes = await dio.get(ApiConstants.adminLiveLocations);

      final attList = attRes.data is List
          ? attRes.data as List
          : (attRes.data['data'] as List? ?? []);
      final empList = empRes.data is List
          ? empRes.data as List
          : (empRes.data['data'] as List? ?? []);
      final salList = salRes.data is List
          ? salRes.data as List
          : (salRes.data['data'] as List? ?? []);
      final locList = locRes.data is List
          ? locRes.data as List
          : (locRes.data['data'] as List? ?? []);

      setState(() {
        _present = attList.where((r) => r['status'] == 'present').length;
        _absent = attList.where((r) => r['status'] == 'absent').length;
        _late = attList.where((r) => r['status'] == 'late').length;
        _total = empList.length;
        _pendingPayroll = salList.where((s) => s['status'] == 'pending').length;
        _paidPayroll = salList.where((s) => s['status'] == 'paid').length;
        _activeLocations = locList.length;
        _lastUpdated = _formattedTime();

        // Store detailed data for dialogs
        _presentEmployees = attList.where((r) => r['status'] == 'present').toList();
        _absentEmployees = attList.where((r) => r['status'] == 'absent').toList();
        _lateEmployees = attList.where((r) => r['status'] == 'late').toList();
        _allEmployees = empList;
        _pendingSalaries = salList.where((s) => s['status'] == 'pending').toList();
        _activeLocationEmployees = locList;
      });
    } catch (e) {
      print('Dashboard error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  String _formattedDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  String _formattedTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  void _showEmployeeList(String title, List<dynamic> employees, Color color) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.people_outline, color: color, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${employees.length}',
                      style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppTheme.textSecondary, height: 1),
              Expanded(
                child: employees.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline,
                          size: 64, color: AppTheme.textSecondary.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'No employees found',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
                    : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: employees.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final emp = employees[i];
                    final name = emp['employee_name'] ?? emp['name'] ?? 'Unknown';
                    final time = emp['check_in'] ?? emp['check_out'] ?? emp['created_at'] ?? '';
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: 0.2),
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                if (time.isNotEmpty)
                                  Text(
                                    time,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showPayrollDetails() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Icon(Icons.payments_outlined, color: AppTheme.amber, size: 28),
                    const SizedBox(width: 12),
                    const Text(
                      'Payroll Summary',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppTheme.textSecondary, height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildPayrollCard('Pending Payments', _pendingPayroll, AppTheme.amber, _pendingSalaries),
                    const SizedBox(height: 12),
                    _buildPayrollCard('Paid Payments', _paidPayroll, AppTheme.teal, []),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPayrollCard(String title, int count, Color color, List<dynamic> items) {
    return GestureDetector(
      onTap: count > 0 ? () => _showPayrollList(title, items, color) : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPayrollList(String title, List<dynamic> items, Color color) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Divider(color: AppTheme.textSecondary, height: 1),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
                    : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = items[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: 0.2),
                            child: Text(
                              item['employee_name']?[0]?.toUpperCase() ?? '?',
                              style: TextStyle(color: color, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['employee_name'] ?? 'Unknown',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Amount: ${item['net_salary'] ?? item['base_salary'] ?? 0}',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendanceRate = _total == 0 ? 0.0 : (_present + _late) / _total;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        _formattedDate(),
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.refresh,
                            size: 12, color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Updated: $_lastUpdated',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Clickable stat cards
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      value: '$_present',
                      label: 'Present today',
                      color: AppTheme.teal,
                      bgColor: const Color(0xFF0D2E2A),
                      icon: Icons.check_circle_outline,
                      onTap: () => _showEmployeeList('Present Employees', _presentEmployees, AppTheme.teal),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      value: '$_absent',
                      label: 'Absent today',
                      color: AppTheme.red,
                      bgColor: const Color(0xFF2E0D0D),
                      icon: Icons.cancel_outlined,
                      onTap: () => _showEmployeeList('Absent Employees', _absentEmployees, AppTheme.red),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      value: '$_late',
                      label: 'Late arrivals',
                      color: AppTheme.amber,
                      bgColor: const Color(0xFF2E2200),
                      icon: Icons.access_time,
                      onTap: () => _showEmployeeList('Late Employees', _lateEmployees, AppTheme.amber),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      value: '$_total',
                      label: 'Total employees',
                      color: AppTheme.primary,
                      bgColor: const Color(0xFF1A1040),
                      icon: Icons.people_outline,
                      onTap: () => _showEmployeeList('All Employees', _allEmployees, AppTheme.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      value: '$_activeLocations',
                      label: 'Active locations',
                      color: AppTheme.primary,
                      bgColor: const Color(0xFF0D2E2A),
                      icon: Icons.location_on_outlined,
                      onTap: () => _showEmployeeList('Active Locations', _activeLocationEmployees, AppTheme.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      value: '$_pendingPayroll',
                      label: 'Pending payroll',
                      color: AppTheme.amber,
                      bgColor: const Color(0xFF2E2200),
                      icon: Icons.payments_outlined,
                      onTap: _showPayrollDetails,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Attendance rate
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Attendance Rate',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: attendanceRate,
                        minHeight: 8,
                        backgroundColor:
                        AppTheme.textSecondary.withValues(alpha: 0.2),
                        valueColor:
                        const AlwaysStoppedAnimation(AppTheme.primary),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(attendanceRate * 100).round()}% — ${_present + _late} of $_total employees',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required String value,
    required String label,
    required Color color,
    required Color bgColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(icon, color: color.withValues(alpha: 0.5), size: 28),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}