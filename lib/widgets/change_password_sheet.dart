import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

/// A bottom sheet for changing the user's password.
/// Used by both [EmployeeProfileScreen] and [AdminProfileScreen].
///
/// [onSuccess] is called after the password has been successfully changed
/// and the new JWT has been saved to secure storage.
class ChangePasswordSheet extends StatefulWidget {
  final VoidCallback? onSuccess;

  const ChangePasswordSheet({super.key, this.onSuccess});

  static Future<void> show(BuildContext context,
      {VoidCallback? onSuccess}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangePasswordSheet(onSuccess: onSuccess),
    );
  }

  @override
  State<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _loading = false;

  // ── Password strength ─────────────────────────────────────────────────────
  double _strength = 0;
  String _strengthLabel = '';
  Color _strengthColor = Colors.transparent;

  void _evaluateStrength(String pwd) {
    double score = 0;
    if (pwd.length >= 8) score += 0.25;
    if (pwd.contains(RegExp(r'[A-Z]'))) score += 0.2;
    if (pwd.contains(RegExp(r'[a-z]'))) score += 0.2;
    if (pwd.contains(RegExp(r'[0-9]'))) score += 0.175;
    if (pwd.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) score += 0.175;

    String label;
    Color color;
    if (score < 0.35) {
      label = 'Weak';
      color = Colors.red;
    } else if (score < 0.65) {
      label = 'Fair';
      color = Colors.orange;
    } else if (score < 0.9) {
      label = 'Good';
      color = Colors.lightGreen;
    } else {
      label = 'Strong';
      color = Colors.green;
    }

    setState(() {
      _strength = score;
      _strengthLabel = label;
      _strengthColor = color;
    });
  }

  bool _meetsPolicy(String pwd) {
    return pwd.length >= 8 &&
        pwd.contains(RegExp(r'[A-Z]')) &&
        pwd.contains(RegExp(r'[a-z]')) &&
        pwd.contains(RegExp(r'[0-9]')) &&
        pwd.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await AuthService().changePassword(
        currentPassword: _currentCtrl.text,
        newPassword: _newCtrl.text,
        newPasswordConfirmation: _confirmCtrl.text,
      );

      if (mounted) {
        Navigator.of(context).pop();
        widget.onSuccess?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password changed successfully.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text('Change Password',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('All fields are required.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline)),
              const SizedBox(height: 20),

              // Current password
              _PasswordField(
                controller: _currentCtrl,
                label: 'Current Password',
                showText: _showCurrent,
                onToggle: () => setState(() => _showCurrent = !_showCurrent),
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // New password
              _PasswordField(
                controller: _newCtrl,
                label: 'New Password',
                showText: _showNew,
                onToggle: () => setState(() => _showNew = !_showNew),
                onChanged: _evaluateStrength,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (!_meetsPolicy(v)) {
                    return 'Does not meet password policy';
                  }
                  if (v == _currentCtrl.text) {
                    return 'New password must differ from current';
                  }
                  return null;
                },
              ),

              // Strength meter
              if (_newCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _strength,
                        backgroundColor:
                        theme.colorScheme.outlineVariant.withOpacity(0.3),
                        valueColor:
                        AlwaysStoppedAnimation<Color>(_strengthColor),
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_strengthLabel,
                      style: TextStyle(
                          color: _strengthColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ]),
              ],
              const SizedBox(height: 8),

              // Policy checklist
              _PolicyChecklist(password: _newCtrl.text),
              const SizedBox(height: 16),

              // Confirm password
              _PasswordField(
                controller: _confirmCtrl,
                label: 'Confirm New Password',
                showText: _showConfirm,
                onToggle: () => setState(() => _showConfirm = !_showConfirm),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (v != _newCtrl.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                      : const Text('Update Password',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Internal widgets ──────────────────────────────────────────────────────────

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool showText;
  final VoidCallback onToggle;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;

  const _PasswordField({
    required this.controller,
    required this.label,
    required this.showText,
    required this.onToggle,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: !showText,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: Icon(showText ? Icons.visibility_off : Icons.visibility),
          onPressed: onToggle,
        ),
      ),
    );
  }
}

class _PolicyChecklist extends StatelessWidget {
  final String password;
  const _PolicyChecklist({required this.password});

  @override
  Widget build(BuildContext context) {
    final rules = [
      _Rule('At least 8 characters', password.length >= 8),
      _Rule('Uppercase letter',
          password.contains(RegExp(r'[A-Z]'))),
      _Rule('Lowercase letter',
          password.contains(RegExp(r'[a-z]'))),
      _Rule('Number', password.contains(RegExp(r'[0-9]'))),
      _Rule('Special character (!@#\$…)',
          password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rules
          .map(
            (r) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Icon(
              r.met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 14,
              color: r.met ? Colors.green : Colors.grey,
            ),
            const SizedBox(width: 6),
            Text(r.label,
                style: TextStyle(
                    fontSize: 12,
                    color: r.met ? Colors.green : Colors.grey)),
          ]),
        ),
      )
          .toList(),
    );
  }
}

class _Rule {
  final String label;
  final bool met;
  const _Rule(this.label, this.met);
}