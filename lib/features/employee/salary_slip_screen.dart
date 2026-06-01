import 'package:flutter/material.dart';
import '../../core/constants/app_theme.dart';
import '../../models/salary_model.dart';
import '../../services/salary_service.dart';

class SalarySlipScreen extends StatefulWidget {
  const SalarySlipScreen({super.key});

  @override
  State<SalarySlipScreen> createState() => _SalarySlipScreenState();
}

class _SalarySlipScreenState extends State<SalarySlipScreen> {
  List<SalaryModel> _salaries = [];
  bool _loading = true;
  int  _selectedIndex = 0;

  SalaryModel? get _current =>
      _salaries.isNotEmpty ? _salaries[_selectedIndex] : null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await SalaryService.getMySalaries();
      setState(() => _salaries = data);
    } catch (_) {
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: const Text('Salary Slip',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 20)),
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: AppTheme.primary))
          : _salaries.isEmpty
          ? const Center(
          child: Text('No salary records found',
              style:
              TextStyle(color: AppTheme.textSecondary)))
          : SingleChildScrollView(
        padding:
        const EdgeInsets.fromLTRB(20, 8, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Month selector ──────────────────────────────────
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _salaries.length,
                separatorBuilder: (_, __) =>
                const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final selected = i == _selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(
                            () => _selectedIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.surface,
                        borderRadius:
                        BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _shortMonth(
                            _salaries[i].month),
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            if (_current != null) _buildSlip(_current!),
          ],
        ),
      ),
    );
  }

  Widget _buildSlip(SalaryModel s) {
    final isPaid = s.status == 'paid';
    return Column(
      children: [

        // ── Hero card ───────────────────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2D2B55),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Net Pay — ${_longMonth(s.month)}',
                style: const TextStyle(
                    color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Text(
                'TZS ${_fmt(s.netSalary)}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 10),
              Text(
                isPaid
                    ? 'Paid on ${_paidLabel(s.month)}'
                    : 'Payment pending',
                style: TextStyle(
                    color: isPaid
                        ? AppTheme.teal
                        : AppTheme.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Breakdown card ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _row('Base Salary', s.baseSalary,
                  AppTheme.textPrimary, prefix: ''),
              const Divider(
                  color: Colors.white10, height: 24),
              _row('Allowances', s.allowances, AppTheme.teal,
                  prefix: '+ '),
              const SizedBox(height: 12),
              _row('Deductions', s.deductions, AppTheme.red,
                  prefix: '– '),
              const Divider(
                  color: Colors.white10, height: 24),
              _row('Net Pay', s.netSalary, AppTheme.primary,
                  prefix: '', bold: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(String label, double amount, Color color,
      {String prefix = '', bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: bold
                    ? AppTheme.textPrimary
                    : AppTheme.textSecondary,
                fontWeight:
                bold ? FontWeight.w600 : FontWeight.normal,
                fontSize: 14)),
        Text(
          '$prefix TZS ${_fmt(amount)}',
          style: TextStyle(
              color: color,
              fontWeight:
              bold ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14),
        ),
      ],
    );
  }

  String _fmt(double v) => v
      .toStringAsFixed(0)
      .replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},');

  // "2026-05" → "May"
  String _shortMonth(String ym) {
    try {
      const months = ['Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec'];
      return months[int.parse(ym.split('-')[1]) - 1];
    } catch (_) { return ym; }
  }

  // "2026-05" → "May 2026"
  String _longMonth(String ym) {
    try {
      const months = ['January','February','March','April',
        'May','June','July','August','September',
        'October','November','December'];
      final p = ym.split('-');
      return '${months[int.parse(p[1]) - 1]} ${p[0]}';
    } catch (_) { return ym; }
  }

  // Mock paid date label — "30 Apr 2026"
  String _paidLabel(String ym) {
    try {
      final p = ym.split('-');
      final lastDay = DateUtils.getDaysInMonth(
          int.parse(p[0]), int.parse(p[1]));
      const months = ['Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec'];
      return '$lastDay ${months[int.parse(p[1]) - 1]} ${p[0]}';
    } catch (_) { return ''; }
  }
}