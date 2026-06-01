import 'package:flutter/material.dart';
import '../../core/constants/app_theme.dart';
import '../../core/network/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../models/user_model.dart';

class AdminStaffScreen extends StatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  State<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends State<AdminStaffScreen> {
  List<UserModel> _employees = [];
  List<UserModel> _filtered  = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(_filter);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final dio = DioClient().dio;
      final res = await dio.get(ApiConstants.adminEmployees);
      final list = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      final employees =
      list.map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _employees = employees;
        _filtered  = employees;
      });
    } catch (e) {
      _showError('Failed to load employees');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _filter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _employees
          .where((e) =>
      e.name.toLowerCase().contains(q) ||
          e.email.toLowerCase().contains(q) ||
          (e.department?.toLowerCase().contains(q) ?? false))
          .toList();
    });
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Color _avatarColor(String name) {
    final colors = [
      const Color(0xFF6C63FF),
      const Color(0xFF00BFA5),
      const Color(0xFFFF6B6B),
      const Color(0xFFFFB347),
      const Color(0xFF4FC3F7),
      const Color(0xFFBA68C8),
    ];
    return colors[name.codeUnitAt(0) % colors.length];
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

  void _openAddEmployee() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddEmployeeSheet(
        onSuccess: () {
          _showSuccess('Employee registered successfully');
          _load();
        },
        onError: _showError,
      ),
    );
  }

  void _showEmployeeDetail(UserModel emp) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: _avatarColor(emp.name),
                  child: Text(
                    _initials(emp.name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(emp.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          )),
                      Text(emp.email,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          )),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _infoRow(Icons.work_outline, 'Role', emp.role),
            if (emp.department != null) ...[
              const SizedBox(height: 12),
              _infoRow(Icons.business_outlined, 'Department', emp.department!),
            ],
            if (emp.position != null) ...[
              const SizedBox(height: 12),
              _infoRow(Icons.badge_outlined, 'Position', emp.position!),
            ],
            if (emp.phone != null) ...[
              const SizedBox(height: 12),
              _infoRow(Icons.phone_outlined, 'Phone', emp.phone!),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
            Text(value,
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: const Text(
          'Staff',
          style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 20),
        ),
        actions: [
          IconButton(
            onPressed: _openAddEmployee,
            icon: const Icon(Icons.person_add_outlined,
                color: AppTheme.primary),
            tooltip: 'Add Employee',
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search employee...',
                  hintStyle: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 14),
                  prefixIcon: const Icon(Icons.search,
                      color: AppTheme.textSecondary, size: 20),
                  border: InputBorder.none,
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          // ── Employee list ─────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(
                child: CircularProgressIndicator(
                    color: AppTheme.primary))
                : RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.primary,
              child: _filtered.isEmpty
                  ? const Center(
                  child: Text('No employees found',
                      style: TextStyle(
                          color: AppTheme.textSecondary)))
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                itemCount: _filtered.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final emp = _filtered[i];
                  return GestureDetector(
                    onTap: () => _showEmployeeDetail(emp),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                            _avatarColor(emp.name),
                            child: Text(
                              _initials(emp.name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(emp.name,
                                    style: const TextStyle(
                                        color: AppTheme
                                            .textPrimary,
                                        fontWeight:
                                        FontWeight.w600,
                                        fontSize: 14)),
                                Text(
                                  emp.position ??
                                      emp.department ??
                                      emp.email,
                                  style: const TextStyle(
                                      color: AppTheme
                                          .textSecondary,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding:
                            const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4),
                            decoration: BoxDecoration(
                              color: emp.isAdmin
                                  ? AppTheme.primary
                                  .withOpacity(0.15)
                                  : AppTheme.teal
                                  .withOpacity(0.12),
                              borderRadius:
                              BorderRadius.circular(20),
                            ),
                            child: Text(
                              emp.role,
                              style: TextStyle(
                                color: emp.isAdmin
                                    ? AppTheme.primary
                                    : AppTheme.teal,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right,
                              color: AppTheme.textSecondary,
                              size: 18),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddEmployee,
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Add Employee',
            style:
            TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Add Employee Sheet ─────────────────────────────────────────────────────
class _AddEmployeeSheet extends StatefulWidget {
  final VoidCallback onSuccess;
  final void Function(String) onError;

  const _AddEmployeeSheet({
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<_AddEmployeeSheet> createState() => _AddEmployeeSheetState();
}

class _AddEmployeeSheetState extends State<_AddEmployeeSheet> {
  final _nameCtrl       = TextEditingController();
  final _emailCtrl      = TextEditingController();
  final _passwordCtrl   = TextEditingController();
  final _departmentCtrl = TextEditingController();
  final _positionCtrl   = TextEditingController();
  final _phoneCtrl      = TextEditingController();
  String _role = 'employee';
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _departmentCtrl.dispose();
    _positionCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name     = _nameCtrl.text.trim();
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      widget.onError('Name, email and password are required');
      return;
    }
    if (password.length < 6) {
      widget.onError('Password must be at least 6 characters');
      return;
    }

    setState(() => _loading = true);
    try {
      final dio = DioClient().dio;
      await dio.post(ApiConstants.adminEmployees, data: {
        'name':       name,
        'email':      email,
        'password':   password,
        'role':       _role,
        if (_departmentCtrl.text.trim().isNotEmpty)
          'department': _departmentCtrl.text.trim(),
        if (_positionCtrl.text.trim().isNotEmpty)
          'position': _positionCtrl.text.trim(),
        if (_phoneCtrl.text.trim().isNotEmpty)
          'phone': _phoneCtrl.text.trim(),
      });
      if (mounted) Navigator.of(context).pop();
      widget.onSuccess();
    } catch (e) {
      widget.onError('Failed to register employee. Check email uniqueness.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    bool? obscureState,
    VoidCallback? onToggleObscure,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure ? (obscureState ?? true) : false,
        keyboardType: keyboardType,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              color: AppTheme.textSecondary, fontSize: 13),
          prefixIcon:
          Icon(icon, color: AppTheme.textSecondary, size: 18),
          suffixIcon: obscure
              ? IconButton(
            icon: Icon(
              obscureState == true
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppTheme.textSecondary,
              size: 18,
            ),
            onPressed: onToggleObscure,
          )
              : null,
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 36),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Register New Employee',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Credentials will be shared with the employee to log in.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 20),
            // Required fields
            _field(
                controller: _nameCtrl,
                label: 'Full Name *',
                icon: Icons.person_outline),
            const SizedBox(height: 10),
            _field(
                controller: _emailCtrl,
                label: 'Email *',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 10),
            _field(
              controller: _passwordCtrl,
              label: 'Password *',
              icon: Icons.lock_outline,
              obscure: true,
              obscureState: _obscurePassword,
              onToggleObscure: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 10),
            // Role toggle
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings_outlined,
                      color: AppTheme.textSecondary, size: 18),
                  const SizedBox(width: 12),
                  const Text('Role',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13)),
                  const Spacer(),
                  _roleChip('employee'),
                  const SizedBox(width: 8),
                  _roleChip('admin'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Optional fields
            _field(
                controller: _departmentCtrl,
                label: 'Department',
                icon: Icons.business_outlined),
            const SizedBox(height: 10),
            _field(
                controller: _positionCtrl,
                label: 'Position / Title',
                icon: Icons.badge_outlined),
            const SizedBox(height: 10),
            _field(
                controller: _phoneCtrl,
                label: 'Phone',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            // Submit button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  AppTheme.primary.withOpacity(0.4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _loading
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : const Text('Register Employee',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleChip(String role) {
    final selected = _role == role;
    return GestureDetector(
      onTap: () => setState(() => _role = role),
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary
              : AppTheme.textSecondary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          role,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}