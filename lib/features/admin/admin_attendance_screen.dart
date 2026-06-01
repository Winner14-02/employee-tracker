import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import '../../core/constants/app_theme.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../models/attendance_model.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  List<AttendanceModel> _records  = [];
  List<AttendanceModel> _filtered = [];
  bool _loading = true;
  String? _selectedDate;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now().toIso8601String().substring(0, 10);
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
      final res = await dio.get(
        ApiConstants.adminAttendance,
        queryParameters: _selectedDate != null
            ? {'date': _selectedDate}
            : {},
      );
      final list = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      final records = list
          .map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _records  = records;
        _filtered = records;
      });
    } catch (e) {
      _showError('Failed to load attendance');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _filter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _records.where((r) {
        final name = (r.employeeName ?? '').toLowerCase();
        return name.contains(q);
      }).toList();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate != null
          ? DateTime.parse(_selectedDate!)
          : DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (_, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.primary,
            onSurface: AppTheme.textPrimary,
            surface: AppTheme.card,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() =>
      _selectedDate = picked.toIso8601String().substring(0, 10));
      _load();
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

  void _openFullImage(String imageUrl) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _FullImageScreen(imageUrl: imageUrl),
    ));
  }

  void _showDetail(AttendanceModel r) {
    final statusColor = r.status == 'present'
        ? AppTheme.teal
        : r.status == 'late'
        ? AppTheme.amber
        : AppTheme.red;

    // FIX: use ApiConstants.photoUrl() instead of non-existent ApiConstants.storageUrl
    final imageUrl = r.photoUrl != null && r.photoUrl!.isNotEmpty
        ? ApiConstants.photoUrl(r.photoUrl)
        : null;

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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.employeeName ?? 'Unknown',
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700),
                    ),
                    Text(
                      r.date,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    // FIX: withOpacity deprecated → withValues(alpha:)
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    r.status[0].toUpperCase() + r.status.substring(1),
                    style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (imageUrl != null) ...[
              GestureDetector(
                onTap: () => _openFullImage(imageUrl),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 180,
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Center(
                            child: Icon(Icons.broken_image_outlined,
                                color: AppTheme.textSecondary, size: 40),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          // FIX: withOpacity deprecated → withValues(alpha:)
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.zoom_in,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _detailRow(Icons.login_outlined, 'Check In', r.checkIn ?? '—'),
            const SizedBox(height: 12),
            _detailRow(Icons.logout_outlined, 'Check Out', r.checkOut ?? '—'),
            const SizedBox(height: 12),
            if (r.latitude != null && r.longitude != null)
              _LocationRow(lat: r.latitude!, lng: r.longitude!)
            else
              _detailRow(Icons.location_on_outlined, 'Location', '—'),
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
        title: const Text(
          'All Attendance',
          style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 20),
        ),
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined,
                color: AppTheme.primary),
            tooltip: 'Filter by date',
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Search employee...',
                  hintStyle: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 14),
                  prefixIcon: Icon(Icons.search,
                      color: AppTheme.textSecondary, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          // ── Date label ──────────────────────────────────────────────
          if (_selectedDate != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                children: [
                  const Icon(Icons.filter_list,
                      color: AppTheme.textSecondary, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Showing: $_selectedDate',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _selectedDate = null);
                      _load();
                    },
                    child: const Text(
                      'Clear',
                      style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          // ── List ────────────────────────────────────────────────────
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
                  child: Text('No records found',
                      style: TextStyle(
                          color: AppTheme.textSecondary)))
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                    20, 8, 20, 30),
                itemCount: _filtered.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (_, i) =>
                    _recordTile(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordTile(AttendanceModel r) {
    String badgeLabel;
    Color  badgeColor;
    if (r.checkOut != null) {
      badgeLabel = 'Out';
      badgeColor = AppTheme.textSecondary;
    } else if (r.status == 'late') {
      badgeLabel = 'Late';
      badgeColor = AppTheme.amber;
    } else if (r.checkIn != null) {
      badgeLabel = 'In';
      badgeColor = AppTheme.teal;
    } else {
      badgeLabel = 'Absent';
      badgeColor = AppTheme.red;
    }

    final checkInDisplay = r.checkIn ?? 'Not checked in';

    return GestureDetector(
      onTap: () => _showDetail(r),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: _avatarColor(r.employeeName),
              child: Text(
                _initials(r.employeeName),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.employeeName ?? 'Unknown',
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                  Text(
                    checkInDisplay,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                // FIX: withOpacity deprecated → withValues(alpha:)
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badgeLabel,
                style: TextStyle(
                    color: badgeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Async location name widget ─────────────────────────────────────────────
class _LocationRow extends StatefulWidget {
  final double lat;
  final double lng;
  const _LocationRow({required this.lat, required this.lng});

  @override
  State<_LocationRow> createState() => _LocationRowState();
}

class _LocationRowState extends State<_LocationRow> {
  String _location = 'Loading...';

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    try {
      final placemarks =
      await placemarkFromCoordinates(widget.lat, widget.lng);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final parts = [p.street, p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        setState(() => _location = parts.isNotEmpty
            ? parts.join(', ')
            : '${widget.lat.toStringAsFixed(5)}, ${widget.lng.toStringAsFixed(5)}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _location =
        '${widget.lat.toStringAsFixed(5)}, ${widget.lng.toStringAsFixed(5)}');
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

// ── Full-screen zoomable image ─────────────────────────────────────────────
class _FullImageScreen extends StatelessWidget {
  final String imageUrl;
  const _FullImageScreen({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Check-in Photo',
            style: TextStyle(color: Colors.white, fontSize: 16)),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 60,
            ),
          ),
        ),
      ),
    );
  }
}