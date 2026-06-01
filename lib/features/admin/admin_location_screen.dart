import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import '../../core/constants/app_theme.dart';
import '../../core/network/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../models/location_model.dart';

class AdminLocationScreen extends StatefulWidget {
  const AdminLocationScreen({super.key});

  @override
  State<AdminLocationScreen> createState() => _AdminLocationScreenState();
}

class _AdminLocationScreenState extends State<AdminLocationScreen> {
  List<LocationModel> _locations = [];
  bool _loading = true;
  Timer? _refreshTimer;
  DateTime? _lastRefreshed;

  @override
  void initState() {
    super.initState();
    _load();
    // Auto-refresh every 2 minutes
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 2),
          (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final dio = DioClient().dio;
      // FIX: adminLocations doesn't exist → use adminLiveLocations
      final res = await dio.get(ApiConstants.adminLiveLocations);
      final list = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      final locations = list
          .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _locations     = locations;
        _lastRefreshed = DateTime.now();
      });
    } catch (_) {
    } finally {
      if (!silent) setState(() => _loading = false);
    }
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return 'Unknown';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Color _pingStatusColor(DateTime? dt) {
    if (dt == null) return AppTheme.textSecondary;
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes <= 10) return AppTheme.teal;
    if (diff.inMinutes <= 30) return AppTheme.amber;
    return AppTheme.red;
  }

  String _initials(String? name) {
    if (name == null || name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Color _avatarColor(String? name) {
    if (name == null || name.isEmpty) return AppTheme.textSecondary;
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

  void _showDetail(LocationModel loc) {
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
                  // FIX: withOpacity deprecated → withValues(alpha:)
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: _avatarColor(loc.employeeName),
                  child: Text(
                    _initials(loc.employeeName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.employeeName ?? 'Unknown',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Last seen: ${_relativeTime(loc.timestamp)}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _detailRow(
              Icons.access_time_outlined,
              'Timestamp',
              loc.timestamp != null
                  ? loc.timestamp!.toLocal().toString().substring(0, 16)
                  : '—',
            ),
            const SizedBox(height: 12),
            _LocationDetailRow(
                latitude: loc.latitude, longitude: loc.longitude),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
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
        Expanded(
          child: Column(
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Locations',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 20),
            ),
            if (_lastRefreshed != null)
              Text(
                'Updated ${_relativeTime(_lastRefreshed)}',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _load(),
            icon: const Icon(Icons.refresh, color: AppTheme.primary),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.primary,
        child: _locations.isEmpty
            ? Center(
          // FIX: removed erroneous `const` on Column with
          // non-const children — was causing a compile error
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.location_off_outlined,
                  color: AppTheme.textSecondary, size: 48),
              SizedBox(height: 12),
              Text('No live locations available',
                  style: TextStyle(
                      color: AppTheme.textSecondary)),
              SizedBox(height: 4),
              Text('Employees send pings every 5 minutes',
                  style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12)),
            ],
          ),
        )
            : ListView.separated(
          padding:
          const EdgeInsets.fromLTRB(20, 12, 20, 30),
          itemCount: _locations.length,
          separatorBuilder: (_, __) =>
          const SizedBox(height: 10),
          itemBuilder: (_, i) =>
              _locationTile(_locations[i]),
        ),
      ),
    );
  }

  Widget _locationTile(LocationModel loc) {
    final pingColor = _pingStatusColor(loc.timestamp);

    return GestureDetector(
      onTap: () => _showDetail(loc),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: _avatarColor(loc.employeeName),
                  child: Text(
                    _initials(loc.employeeName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: pingColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.employeeName ?? 'Unknown',
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                  Text(
                    _relativeTime(loc.timestamp),
                    style: TextStyle(color: pingColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Async location name for detail sheet ──────────────────────────────────
class _LocationDetailRow extends StatefulWidget {
  final double latitude;
  final double longitude;
  const _LocationDetailRow(
      {required this.latitude, required this.longitude});

  @override
  State<_LocationDetailRow> createState() => _LocationDetailRowState();
}

class _LocationDetailRowState extends State<_LocationDetailRow> {
  String _location = 'Loading...';

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    try {
      final placemarks =
      await placemarkFromCoordinates(widget.latitude, widget.longitude);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final parts = [p.street, p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        setState(() => _location = parts.isNotEmpty
            ? parts.join(', ')
            : '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _location =
        '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.location_on_outlined,
              color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Location',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12)),
              Text(_location,
                  style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}