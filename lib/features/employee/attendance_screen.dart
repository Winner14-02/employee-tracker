import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import '../../core/constants/app_theme.dart';
import '../../core/constants/api_constants.dart';
import '../../models/attendance_model.dart';
import '../../services/attendance_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<AttendanceModel> _records = [];
  bool _loading = true;

  List<String> get _months {
    final seen = <String>{};
    final list  = <String>[];
    for (final r in _records) {
      final m = r.date.length >= 7 ? r.date.substring(0, 7) : r.date;
      if (seen.add(m)) list.add(m);
    }
    return list;
  }

  String? _selectedMonth;

  List<AttendanceModel> get _filtered => _selectedMonth == null
      ? _records
      : _records.where((r) => r.date.startsWith(_selectedMonth!)).toList();

  int get _present => _filtered.where((r) => r.status == 'present').length;
  int get _absent  => _filtered.where((r) => r.status == 'absent').length;
  int get _late    => _filtered.where((r) => r.status == 'late').length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await AttendanceService.getMyAttendance();
      setState(() {
        _records       = data;
        _selectedMonth = _months.isNotEmpty ? _months.first : null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to load attendance: $e'),
          backgroundColor: AppTheme.red,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      setState(() => _loading = false);
    }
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
    final statusLabel =
        r.status[0].toUpperCase() + r.status.substring(1);
    final displayDate = _formatDisplayDate(r.date);
    // FIX: use ApiConstants.photoUrl() instead of non-existent storageUrl
    final imageUrl = r.photoUrl != null
        ? ApiConstants.photoUrl(r.photoUrl)
        : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Handle bar ─────────────────────────────────────────
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Header row ─────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(displayDate,
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Selfie photo (tappable) ────────────────────────────
            if (imageUrl != null && imageUrl.isNotEmpty) ...[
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
                    // Zoom hint overlay
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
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

            // ── Detail rows ────────────────────────────────────────
            _detailRow(Icons.login_outlined, 'Check In',
                r.checkIn ?? '—'),
            const SizedBox(height: 12),
            _detailRow(Icons.logout_outlined, 'Check Out',
                r.checkOut ?? '—'),
            const SizedBox(height: 12),

            // Location with reverse geocoding
            if (r.latitude != null && r.longitude != null)
              _LocationRow(lat: r.latitude!, lng: r.longitude!)
            else
              _detailRow(Icons.location_on_outlined, 'Location', '—'),

            const SizedBox(height: 12),
            _detailRow(Icons.calendar_today_outlined, 'Date', r.date),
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
        title: const Text('My Attendance',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 20)),
      ),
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

              // ── Month tabs ──────────────────────────────────
              if (_months.isNotEmpty)
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _months.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final m        = _months[i];
                      final selected = m == _selectedMonth;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedMonth = m),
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
                            _formatMonthLabel(m),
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

              // ── Stat cards ──────────────────────────────────
              Row(
                children: [
                  _statCard('$_present', 'Present', AppTheme.teal),
                  const SizedBox(width: 10),
                  _statCard('$_absent', 'Absent', AppTheme.red),
                  const SizedBox(width: 10),
                  _statCard('$_late', 'Late', AppTheme.amber),
                ],
              ),
              const SizedBox(height: 24),

              // ── Records list ────────────────────────────────
              if (_filtered.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Text('No records found',
                        style: TextStyle(
                            color: AppTheme.textSecondary)),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filtered.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
                  itemBuilder: (_, i) => _recordTile(_filtered[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 28,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _recordTile(AttendanceModel r) {
    final statusColor = r.status == 'present'
        ? AppTheme.teal
        : r.status == 'late'
        ? AppTheme.amber
        : AppTheme.red;
    final statusLabel =
        r.status[0].toUpperCase() + r.status.substring(1);
    final displayDate = _formatDisplayDate(r.date);
    final timeRange   = _buildTimeRange(r);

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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayDate,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  if (timeRange.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(timeRange,
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12)),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(statusLabel,
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right,
                color: AppTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  String _buildTimeRange(AttendanceModel r) {
    if (r.checkIn == null) return '';
    final out = r.checkOut != null ? ' – ${r.checkOut}' : '';
    return '${r.checkIn}$out';
  }

  String _formatDisplayDate(String date) {
    try {
      if (date.contains('-') && date.length == 10) {
        final d = DateTime.parse(date);
        const days   = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
        const months = ['Jan','Feb','Mar','Apr','May','Jun',
          'Jul','Aug','Sep','Oct','Nov','Dec'];
        return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
      }
    } catch (_) {}
    return date;
  }

  String _formatMonthLabel(String ym) {
    try {
      final parts = ym.split('-');
      const months = ['Jan','Feb','Mar','Apr','May','Jun',
        'Jul','Aug','Sep','Oct','Nov','Dec'];
      final idx = int.parse(parts[1]) - 1;
      return months[idx];
    } catch (_) {
      return ym;
    }
  }
}

// ── Location row with async reverse geocoding ──────────────────────────────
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
      final placemarks = await placemarkFromCoordinates(
          widget.lat, widget.lng);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final parts = [p.street, p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        setState(() => _location = parts.isNotEmpty
            ? parts.join(', ')
            : '${widget.lat.toStringAsFixed(5)}, '
            '${widget.lng.toStringAsFixed(5)}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _location =
        '${widget.lat.toStringAsFixed(5)}, '
            '${widget.lng.toStringAsFixed(5)}');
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

// ── Full screen zoomable image viewer ──────────────────────────────────────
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
        title: const Text('Selfie',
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