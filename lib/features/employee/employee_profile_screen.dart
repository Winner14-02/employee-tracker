import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/api_constants.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/change_password_sheet.dart';
import '../../../widgets/first_login_banner.dart';
import '../../../router/app_router.dart';

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({super.key});

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  final _authService = AuthService();
  UserModel? _user;
  bool _loading = true;
  bool _showBanner = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await _authService.getProfile();
      if (mounted) {
        setState(() {
          _user = user;
          _showBanner = user.forcePasswordChange;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Photo picker ──────────────────────────────────────────────────────────
  Future<void> _pickPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return;

    try {
      final updated = await _authService.uploadPhoto(picked.path);
      if (mounted) setState(() => _user = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Photo updated.'), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Upload failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Take Photo'),
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choose from Gallery'),
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Log Out')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await AppRouter.logout(context);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = _user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Failed to load profile.'),
            const SizedBox(height: 12),
            TextButton(onPressed: _loadProfile, child: const Text('Retry')),
          ]),
        ),
      );
    }

    final theme = Theme.of(context);
    final photoUrl = ApiConstants.photoUrl(user.profilePhoto);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.3),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: CustomScrollView(
          slivers: [
            // ── App bar ───────────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.primary.withOpacity(0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              title: const Text('My Profile'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Log Out',
                  onPressed: _logout,
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Banner
                  if (_showBanner)
                    FirstLoginBanner(
                      onDismissed: () {
                        setState(() => _showBanner = false);
                        _loadProfile();
                      },
                    ),

                  // ── Avatar card ───────────────────────────────────────
                  _AvatarCard(
                    photoUrl: photoUrl,
                    name: user.name,
                    position: user.position,
                    department: user.department,
                    onEditPhoto: _showPhotoOptions,
                  ),

                  const SizedBox(height: 12),

                  // ── Info card ─────────────────────────────────────────
                  _InfoCard(user: user),

                  const SizedBox(height: 12),

                  // ── Actions card ──────────────────────────────────────
                  _ActionsCard(
                    onChangePassword: () => ChangePasswordSheet.show(
                      context,
                      onSuccess: _loadProfile,
                    ),
                    onLogout: _logout,
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _AvatarCard extends StatelessWidget {
  final String photoUrl;
  final String name;
  final String? position;
  final String? department;
  final VoidCallback onEditPhoto;

  const _AvatarCard({
    required this.photoUrl,
    required this.name,
    required this.onEditPhoto,
    this.position,
    this.department,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Stack(alignment: Alignment.bottomRight, children: [
            CircleAvatar(
              radius: 52,
              backgroundColor: theme.colorScheme.primaryContainer,
              backgroundImage:
              photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
              child: photoUrl.isEmpty
                  ? Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                    fontSize: 40,
                    color: theme.colorScheme.onPrimaryContainer),
              )
                  : null,
            ),
            GestureDetector(
              onTap: onEditPhoto,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primary,
                child: const Icon(Icons.camera_alt,
                    size: 16, color: Colors.white),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Text(name,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          if (position != null) ...[
            const SizedBox(height: 4),
            Text(position!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline)),
          ],
          if (department != null) ...[
            const SizedBox(height: 2),
            Text(department!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
          ],
        ]),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final UserModel user;
  const _InfoCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Account Details',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const Divider(height: 20),
            _InfoRow(icon: Icons.email_outlined, label: 'Email', value: user.email),
            _InfoRow(
                icon: Icons.badge_outlined,
                label: 'Role',
                value: user.role.toUpperCase()),
            if (user.phone != null)
              _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: user.phone!),
            if (user.department != null)
              _InfoRow(
                  icon: Icons.business_outlined,
                  label: 'Department',
                  value: user.department!),
            if (user.position != null)
              _InfoRow(
                  icon: Icons.work_outline,
                  label: 'Position',
                  value: user.position!),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 10),
        SizedBox(
          width: 90,
          child: Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline)),
        ),
        Expanded(
          child: Text(value,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;
  const _ActionsCard(
      {required this.onChangePassword, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.lock_outline),
          title: const Text('Change Password'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onChangePassword,
        ),
        const Divider(height: 1, indent: 16),
        ListTile(
          leading: Icon(Icons.logout, color: Colors.red.shade400),
          title: Text('Log Out',
              style: TextStyle(color: Colors.red.shade400)),
          onTap: onLogout,
        ),
      ]),
    );
  }
}