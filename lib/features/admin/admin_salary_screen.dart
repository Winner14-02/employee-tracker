import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_theme.dart';
import '../../core/network/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../models/user_model.dart';
import '../../models/salary_model.dart';

class AdminSalaryScreen extends StatefulWidget {
  const AdminSalaryScreen({super.key});

  @override
  State<AdminSalaryScreen> createState() => _AdminSalaryScreenState();
}

class _AdminSalaryScreenState extends State<AdminSalaryScreen> {
  // Employees
  List<UserModel> _employees = [];
  UserModel? _selectedEmployee;

  // Salary form
  final _baseCtrl        = TextEditingController(text: '0');
  final _allowancesCtrl  = TextEditingController(text: '0');
  final _deductionsCtrl  = TextEditingController(text: '0');
  double _netPay         = 0;

  // Existing salary records for selected month
  List<SalaryModel> _records  = [];
  bool _loadingRecords = false;
  bool _saving         = false;

  // Month navigation
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _loadEmployees();
    _baseCtrl.addListener(_recalcNet);
    _allowancesCtrl.addListener(_recalcNet);
    _deductionsCtrl.addListener(_recalcNet);
  }

  @override
  void dispose() {
    _baseCtrl.dispose();
    _allowancesCtrl.dispose();
    _deductionsCtrl.dispose();
    super.dispose();
  }

  void _recalcNet() {
    final base       = double.tryParse(_baseCtrl.text) ?? 0;
    final allowances = double.tryParse(_allowancesCtrl.text) ?? 0;
    final deductions = double.tryParse(_deductionsCtrl.text) ?? 0;
    setState(() => _netPay = base + allowances - deductions);
  }

  Future<void> _loadEmployees() async {
    try {
      final dio = DioClient().dio;
      final res = await dio.get(ApiConstants.adminEmployees);
      final list = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      final employees = list
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() => _employees = employees);
      if (employees.isNotEmpty) {
        _onEmployeeSelected(employees.first);
      }
    } catch (_) {}
  }

  Future<void> _loadRecords() async {
    if (_selectedEmployee == null) return;
    setState(() => _loadingRecords = true);
    try {
      final dio = DioClient().dio;
      final monthStr =
          '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';
      final res = await dio.get(
        ApiConstants.adminSalaries,
        queryParameters: {'month': monthStr},
      );
      final list = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      final records = list
          .map((e) => SalaryModel.fromJson(e as Map<String, dynamic>))
          .toList();

      setState(() => _records = records);

      // Pre-fill form if existing record for this employee
      final existing = records.where((s) =>
      s.employeeId == _selectedEmployee!.id).toList();
      if (existing.isNotEmpty) {
        final s = existing.first;
        _baseCtrl.text       = s.baseSalary.toStringAsFixed(0);
        _allowancesCtrl.text = s.allowances.toStringAsFixed(0);
        _deductionsCtrl.text = s.deductions.toStringAsFixed(0);
        _recalcNet();
      } else {
        _baseCtrl.text       = '0';
        _allowancesCtrl.text = '0';
        _deductionsCtrl.text = '0';
        _recalcNet();
      }
    } catch (_) {} finally {
      setState(() => _loadingRecords = false);
    }
  }

  void _onEmployeeSelected(UserModel emp) {
    setState(() => _selectedEmployee = emp);
    _loadRecords();
  }

  void _prevMonth() {
    setState(() =>
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1));
    _loadRecords();
  }

  void _nextMonth() {
    final now = DateTime.now();
    if (_selectedMonth.year == now.year &&
        _selectedMonth.month == now.month) return;
    setState(() =>
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1));
    _loadRecords();
  }

  Future<void> _save() async {
    if (_selectedEmployee == null) return;
    setState(() => _saving = true);
    try {
      final dio = DioClient().dio;
      final monthStr =
          '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';
      await dio.post(ApiConstants.adminSalaries, data: {
        'employee_id': _selectedEmployee!.id,
        'month':       monthStr,
        'base_salary': double.tryParse(_baseCtrl.text) ?? 0,
        'allowances':  double.tryParse(_allowancesCtrl.text) ?? 0,
        'deductions':  double.tryParse(_deductionsCtrl.text) ?? 0,
      });
      _showSuccess('Salary record saved');
      _loadRecords();
    } catch (_) {
      _showError('Failed to save salary record');
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _markPaid(SalaryModel salary) async {
    try {
      final dio = DioClient().dio;
      await dio.patch('${ApiConstants.adminSalaries}/${salary.id}/pay');
      _showSuccess('Marked as paid');
      _loadRecords();
    } catch (_) {
      _showError('Failed to mark as paid');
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

  String _monthLabel() {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[_selectedMonth.month - 1]} ${_selectedMonth.year}';
  }

  String _formatNumber(double v) {
    if (v == v.truncate()) {
      return v.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (m) => '${m[1]},');
    }
    return v.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: const Text(
          'Manage Payroll',
          style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Month navigator ───────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _prevMonth,
                  icon: const Icon(Icons.chevron_left,
                      color: AppTheme.textPrimary),
                ),
                Text(
                  _monthLabel(),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  onPressed: _nextMonth,
                  icon: const Icon(Icons.chevron_right,
                      color: AppTheme.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Employee dropdown ─────────────────────────────────
            const Text(
              'Select employee',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<UserModel>(
                  value: _selectedEmployee,
                  isExpanded: true,
                  dropdownColor: AppTheme.card,
                  icon: const Icon(Icons.keyboard_arrow_down,
                      color: AppTheme.textSecondary),
                  style: const TextStyle(
                      color: AppTheme.textPrimary, fontSize: 14),
                  items: _employees.map((emp) {
                    return DropdownMenuItem(
                      value: emp,
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline,
                              color: AppTheme.textSecondary, size: 18),
                          const SizedBox(width: 10),
                          Text(emp.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (emp) {
                    if (emp != null) _onEmployeeSelected(emp);
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Salary fields ─────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _salaryField(
                    label: 'Base Salary (TZS)',
                    controller: _baseCtrl,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _salaryField(
                    label: 'Allowances',
                    controller: _allowancesCtrl,
                    color: AppTheme.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _salaryField(
                    label: 'Deductions',
                    controller: _deductionsCtrl,
                    color: AppTheme.red,
                  ),
                ),
                const SizedBox(width: 12),
                // Net Pay (read-only)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Net Pay',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppTheme.primary.withOpacity(0.3)),
                        ),
                        child: Text(
                          _formatNumber(_netPay),
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Save button ───────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (_saving || _selectedEmployee == null)
                    ? null
                    : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  AppTheme.primary.withOpacity(0.4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : const Text(
                  'Save Salary Record',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // ── Records for this month ────────────────────────────
            const Text(
              'This Month\'s Records',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            if (_loadingRecords)
              const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary))
            else if (_records.isEmpty)
              const Center(
                child: Text('No salary records for this month',
                    style: TextStyle(color: AppTheme.textSecondary)),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _records.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _salaryTile(_records[i]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _salaryField({
    required String label,
    required TextEditingController controller,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))
            ],
            style: TextStyle(
                color: color, fontWeight: FontWeight.w600, fontSize: 16),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding:
              EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _salaryTile(SalaryModel s) {
    final isPaid    = s.status == 'paid';
    final netPay    = s.baseSalary + s.allowances - s.deductions;
    final empName   = s.employeeName ?? 'Employee #${s.employeeId}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(empName,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  'Net: TZS ${_formatNumber(netPay)}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          if (isPaid)
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.teal.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Paid',
                  style: TextStyle(
                      color: AppTheme.teal,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            )
          else
            SizedBox(
              height: 32,
              child: ElevatedButton(
                onPressed: () => _markPaid(s),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: const Text('Pay',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}