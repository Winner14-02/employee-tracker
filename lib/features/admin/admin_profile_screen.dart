import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/api_constants.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/change_password_sheet.dart';
import '../../../widgets/first_login_banner.dart';
import '../../../router/app_router.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = _user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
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
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.tertiary,
                        theme.colorScheme.tertiary.withOpacity(0.6),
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
                  if (_showBanner)
                    FirstLoginBanner(
                      onDismissed: () {
                        setState(() => _showBanner = false);
                        _loadProfile();
                      },
                    ),

                  // Avatar card with ADMIN badge
                  Card(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        Stack(alignment: Alignment.bottomRight, children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor:
                            theme.colorScheme.tertiaryContainer,
                            backgroundImage: photoUrl.isNotEmpty
                                ? NetworkImage(photoUrl)
                                : null,
                            child: photoUrl.isEmpty
                                ? Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                  fontSize: 40,
                                  color: theme.colorScheme
                                      .onTertiaryContainer),
                            )
                                : null,
                          ),
                          GestureDetector(
                            onTap: _showPhotoOptions,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: theme.colorScheme.tertiary,
                              child: const Icon(Icons.camera_alt,
                                  size: 16, color: Colors.white),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 14),
                        Text(user.name,
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.tertiary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: theme.colorScheme.tertiary
                                    .withOpacity(0.4)),
                          ),
                          child: Text(
                            'ADMIN',
                            style: TextStyle(
                              color: theme.colorScheme.tertiary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        if (user.position != null) ...[
                          const SizedBox(height: 6),
                          Text(user.position!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.outline)),
                        ],
                        if (user.department != null) ...[
                          const SizedBox(height: 2),
                          Text(user.department!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline)),
                        ],
                      ]),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Info card
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Account Details',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const Divider(height: 20),
                          _InfoRow(
                              icon: Icons.email_outlined,
                              label: 'Email',
                              value: user.email),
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
                          if (user.lastLoginAt != null)
                            _InfoRow(
                                icon: Icons.access_time,
                                label: 'Last Login',
                                value: _formatDate(user.lastLoginAt!)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Actions card
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(children: [
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text('Change Password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => ChangePasswordSheet.show(
                          context,
                          onSuccess: _loadProfile,
                        ),
                      ),
                      const Divider(height: 1, indent: 16),
                      ListTile(
                        leading:
                        Icon(Icons.logout, color: Colors.red.shade400),
                        title: Text('Log Out',
                            style:
                            TextStyle(color: Colors.red.shade400)),
                        onTap: _logout,
                      ),
                    ]),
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

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}  '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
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
        Icon(icon, size: 18, color: theme.colorScheme.tertiary),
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