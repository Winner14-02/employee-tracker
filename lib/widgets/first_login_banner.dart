import 'package:flutter/material.dart';
import 'change_password_sheet.dart';

/// A dismissable banner shown at the top of profile screens when
/// [forcePasswordChange] is true.
///
/// Provides an "Update Now" action that opens [ChangePasswordSheet].
/// Calls [onDismissed] when either dismissed or after successful password change,
/// so the parent can refresh its state.
class FirstLoginBanner extends StatefulWidget {
  final VoidCallback? onDismissed;

  const FirstLoginBanner({super.key, this.onDismissed});

  @override
  State<FirstLoginBanner> createState() => _FirstLoginBannerState();
}

class _FirstLoginBannerState extends State<FirstLoginBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  void _dismiss() async {
    await _ctrl.reverse();
    widget.onDismissed?.call();
  }

  void _openPasswordSheet() {
    ChangePasswordSheet.show(
      context,
      onSuccess: _dismiss,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3CD),
            border: Border.all(color: const Color(0xFFFFD700), width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline,
                  color: Color(0xFF856404), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Please change your default password',
                      style: TextStyle(
                        color: Color(0xFF856404),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Your account was set up with a temporary password. '
                          'Update it now to secure your account.',
                      style: TextStyle(
                          color: Color(0xFF856404), fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _openPasswordSheet,
                      child: const Text(
                        'Update Now →',
                        style: TextStyle(
                          color: Color(0xFF856404),
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _dismiss,
                child: const Icon(Icons.close,
                    color: Color(0xFF856404), size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}