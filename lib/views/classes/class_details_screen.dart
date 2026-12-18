import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/session_service.dart';
import 'add_session_screen.dart';
import 'edit_class_screen.dart';
import 'view_class_students_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classData;

  const ClassDetailsScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  final SessionService _sessionService = SessionService();

  late Future<List<dynamic>> _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  void _loadSessions() {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      _sessionsFuture = Future.error(
        Exception('Class ID not found.'),
      );
      return;
    }

    _sessionsFuture = _sessionService.getSessionsByClass(mongoId);
  }

  Future<void> _refreshSessions() async {
    setState(() {
      _loadSessions();
    });

    await _sessionsFuture;
  }

  Future<void> _openViewStudents() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewClassStudentsScreen(
          classData: widget.classData,
        ),
      ),
    );
  }

  Future<void> _openEditClass() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditClassScreen(
          classData: widget.classData,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openAddSession() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: widget.classData,
        ),
      ),
    );

    if (mounted) {
      _refreshSessions();
    }
  }

  Future<void> _openEditSession(dynamic session) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: widget.classData,
          sessionData: session,
        ),
      ),
    );

    if (mounted) {
      _refreshSessions();
    }
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';

    final date = DateTime.tryParse(dateValue.toString());

    if (date == null) return dateValue.toString();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(dynamic timeValue) {
    if (timeValue == null) return 'N/A';

    final time = timeValue.toString();

    if (time.isEmpty) return 'N/A';

    return time;
  }

  String _getSessionStatus(dynamic session) {
    if (session is! Map) return 'Upcoming';

    final status = session['status']?.toString() ?? '';

    if (status.toLowerCase() == 'cancelled') {
      return 'Cancelled';
    }

    final dateValue = session['sessionDate'];
    final startValue = session['startTime']?.toString();
    final endValue = session['endTime']?.toString();

    if (dateValue == null || startValue == null || endValue == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final date = DateTime.tryParse(dateValue.toString());

    if (date == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startParts = startValue.split(':');
    final endParts = endValue.split(':');

    if (startParts.length < 2 || endParts.length < 2) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startHour = int.tryParse(startParts[0]);
    final startMinute = int.tryParse(startParts[1]);
    final endHour = int.tryParse(endParts[0]);
    final endMinute = int.tryParse(endParts[1]);

    if (startHour == null ||
        startMinute == null ||
        endHour == null ||
        endMinute == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      startHour,
      startMinute,
    );

    final endDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      endHour,
      endMinute,
    );

    final now = DateTime.now();

    if (now.isBefore(startDateTime)) {
      return 'Upcoming';
    }

    if (now.isBefore(endDateTime)) {
      return 'Ongoing';
    }

    return 'Completed';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Upcoming':
        return AppColors.primary;
      case 'Ongoing':
        return AppColors.success;
      case 'Completed':
        return AppColors.textSecondary;
      case 'Cancelled':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  Widget _buildDetail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value.isEmpty ? 'N/A' : value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(dynamic session) {
    final sessionMap = session is Map
        ? Map<String, dynamic>.from(session)
        : <String, dynamic>{};

    final status = _getSessionStatus(sessionMap);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openEditSession(sessionMap),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _formatDate(sessionMap['sessionDate']),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor(status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _statusColor(status),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatTime(sessionMap['startTime'])} - '
                    '${_formatTime(sessionMap['endTime'])}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Tap to edit session',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: 16,
        color: AppColors.primary,
      ),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.primary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(
          color: AppColors.primary,
          width: 1.2,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Class Details'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshSessions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: AppColors.surface,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.classData.className,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildDetail(
                      'Class ID',
                      widget.classData.classId,
                    ),
                    _buildDetail(
                      'Grade',
                      widget.classData.grade,
                    ),
                    _buildDetail(
                      'Daily Fee',
                      'Rs. ${widget.classData.dailyFee.toStringAsFixed(2)}',
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            label: 'View Students',
                            icon: Icons.people_outline,
                            onPressed: _openViewStudents,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildActionButton(
                            label: 'Edit Class',
                            icon: Icons.edit_outlined,
                            onPressed: _openEditClass,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Class Sessions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: _refreshSessions,
                  icon: const Icon(
                    Icons.refresh,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<dynamic>>(
              future: _sessionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text(
                          'Failed to load sessions.',
                          style: TextStyle(color: AppColors.warning),
                        ),
                        TextButton(
                          onPressed: _refreshSessions,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  );
                }

                final sessions = snapshot.data ?? [];

                if (sessions.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No sessions added yet.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: sessions.map(_buildSessionCard).toList(),
                );
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openAddSession,
                icon: const Icon(Icons.add),
                label: const Text('Add Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.classes,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}