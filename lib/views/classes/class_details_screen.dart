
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
  State<ClassDetailsScreen> createState() =>
      _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  final SessionService _sessionService = SessionService();

  Future<List<dynamic>>? _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  void _loadSessions() {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      _sessionsFuture = Future.error(
        Exception('Class MongoDB ID not found'),
      );
      return;
    }

    _sessionsFuture =
        _sessionService.getSessionsByClass(mongoId);
  }

  void _refreshSessions() {
    setState(() {
      _loadSessions();
    });
  }

  void _openViewStudents() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewClassStudentsScreen(
          classData: widget.classData,
        ),
      ),
    );
  }

  Future<void> _openAddSession() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: widget.classData,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _refreshSessions();
    }
  }

  Future<void> _openEditSession(
    Map<String, dynamic> session,
  ) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: widget.classData,
          sessionData: session,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _refreshSessions();
    }
  }

  String _formatDate(String? date) {
    if (date == null || date.isEmpty) {
      return 'Date unavailable';
    }

    final parts = date.split('-');

    if (parts.length != 3) {
      return date;
    }

    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _formatTime(String? time) {
    if (time == null || time.isEmpty) {
      return '--:--';
    }

    try {
      final parts = time.split(':');

      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      final period = hour >= 12 ? 'PM' : 'AM';

      final displayHour =
          hour % 12 == 0 ? 12 : hour % 12;

      return '${displayHour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return time;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return Colors.green;

      case 'Cancelled':
        return Colors.red;

      default:
        return Colors.orange;
    }
  }

  String _getSessionStatus(Map<String, dynamic> session) {
    final savedStatus =
        session['status']?.toString() ?? 'Upcoming';

    if (savedStatus == 'Cancelled') {
      return 'Cancelled';
    }

    try {
      final dateValue = session['date']?.toString() ?? '';
      final startValue =
          session['startTime']?.toString() ?? '';
      final endValue =
          session['endTime']?.toString() ?? '';

      final date = DateTime.parse(dateValue);

      final startParts = startValue.split(':');
      final endParts = endValue.split(':');

      final start = DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final end = DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      final now = DateTime.now();

      if (now.isBefore(start)) {
        return 'Upcoming';
      } else if (now.isBefore(end)) {
        return 'Ongoing';
      } else {
        return 'Completed';
      }
    } catch (e) {
      debugPrint('Session status error: $e');
      return savedStatus;
    }
  }

  @override
  Widget build(BuildContext context) {
    final classData = widget.classData;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Class Details'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: AppColors.surface,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      classData.className,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _buildDetail(
                      'Class ID',
                      classData.classId,
                    ),

                    _buildDetail(
                      'Grade',
                      classData.grade,
                    ),

                    _buildDetail(
                      'Hall Number',
                      classData.hallNumber,
                    ),

                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _openViewStudents,
                        icon: const Icon(
                          Icons.people_outline,
                          size: 17,
                        ),
                        label: const Text('View Students'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.classes,
                          side: BorderSide(
                            color: AppColors.classes,
                            width: 1,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  EditClassScreen(
                                classData: classData,
                              ),
                            ),
                          );

                          if (!mounted) return;

                          Navigator.pop(context, true);
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 16,
                        ),
                        label: const Text('Edit Class'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.classes,
                          side: BorderSide(
                            color: AppColors.classes,
                            width: 1,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Class Sessions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: _refreshSessions,
                  icon: const Icon(Icons.refresh),
                  color: AppColors.classes,
                  tooltip: 'Refresh Sessions',
                ),
              ],
            ),

            const SizedBox(height: 12),

            FutureBuilder<List<dynamic>>(
              future: _sessionsFuture ?? Future.value([]),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Card(
                    color: AppColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 35,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Unable to load sessions.',
                            style: TextStyle(
                              color: Colors.red,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _refreshSessions,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final sessions = snapshot.data ?? [];

                if (sessions.isEmpty) {
                  return Card(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_note,
                              size: 40,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No sessions added yet.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: List.generate(
                    sessions.length,
                    (index) {
                      final session =
                          Map<String, dynamic>.from(
                        sessions[index] as Map,
                      );

                      final date =
                          session['date']?.toString();

                      final startTime =
                          session['startTime']?.toString();

                      final endTime =
                          session['endTime']?.toString();

                      final status =
                          _getSessionStatus(session);

                      return InkWell(
                        onTap: () {
                          _openEditSession(session);
                        },
                        borderRadius:
                            BorderRadius.circular(14),
                        child: Card(
                          color: AppColors.surface,
                          elevation: 2,
                          margin: const EdgeInsets.only(
                            bottom: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Session ${index + 1}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight:
                                            FontWeight.bold,
                                        color:
                                            AppColors.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            _statusColor(status)
                                                .withOpacity(0.12),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color:
                                              _statusColor(status),
                                          fontSize: 12,
                                          fontWeight:
                                              FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const Divider(height: 24),

                                _sessionInfo(
                                  Icons.calendar_month,
                                  'Date',
                                  _formatDate(date),
                                ),

                                const SizedBox(height: 12),

                                _sessionInfo(
                                  Icons.access_time,
                                  'Time',
                                  '${_formatTime(startTime)} - '
                                      '${_formatTime(endTime)}',
                                ),

                                const SizedBox(height: 10),

                                const Align(
                                  alignment: Alignment.centerRight,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 15,
                                        color: AppColors.classes,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Tap to edit',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.classes,
                                          fontWeight:
                                              FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openAddSession,
                icon: const Icon(Icons.add),
                label: const Text('Add Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.classes,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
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

  Widget _buildDetail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionInfo(
    IconData icon,
    String title,
    String value,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: AppColors.classes,
        ),
        const SizedBox(width: 10),
        Text(
          '$title: ',
          style: const TextStyle(
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
