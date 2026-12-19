class ClassModel {
  final int? id;
  final String? mongoId;
  final String className;
  final String classId;
  final int studentsCount;
  final String grade;
  final String hallNumber;
  final String? classDate;
  final String? startTime;
  final String? endTime;
  final bool isCancelled;
  final double dailyFee;
  final bool isSynced;
  final String syncStatus; // pending, synced, failed
  final bool isDeleted;

  ClassModel({
    this.id,
    this.mongoId,
    required this.className,
    required this.classId,
    required this.studentsCount,
    required this.grade,
    required this.hallNumber,
    this.classDate,
    this.startTime,
    this.endTime,
    this.isCancelled = false,
    this.dailyFee = 0,
    bool? isSynced,
    String? syncStatus,
    this.isDeleted = false,
  })  : syncStatus = syncStatus ?? ((isSynced ?? true) ? 'synced' : 'pending'),
        isSynced = isSynced ?? ((syncStatus ?? 'synced') == 'synced');

  Map<String, dynamic> toMap() {
    return {
      'mongoId': mongoId,
      'className': className,
      'classId': classId,
      'studentsCount': studentsCount,
      'grade': grade,
      'hallNumber': hallNumber,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'isCancelled': isCancelled ? 1 : 0,
      'dailyFee': dailyFee,
      'isSynced': isSynced ? 1 : 0,
      'syncStatus': syncStatus,
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'classId': classId,
      'studentsCount': studentsCount,
      'grade': grade,
      'hallNumber': hallNumber,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'dailyFee': dailyFee,
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    final syncedRaw = map['isSynced'];
    final synced = syncedRaw == null ? true : (syncedRaw == 1 || syncedRaw == true);
    final statusRaw = map['syncStatus']?.toString();
    final resolvedStatus = (statusRaw == null || statusRaw.isEmpty)
        ? (synced ? 'synced' : 'pending')
        : statusRaw;

    return ClassModel(
      id: map['id'] as int?,
      mongoId: map['mongoId'] as String?,
      className: map['className'] as String,
      classId: map['classId'] as String,
      studentsCount: map['studentsCount'] as int,
      grade: map['grade'] as String,
      hallNumber: (map['hallNumber'] ?? '') as String,
      classDate: map['classDate'] as String?,
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isCancelled: map['isCancelled'] == 1 || map['isCancelled'] == true,
      dailyFee: (map['dailyFee'] as num?)?.toDouble() ?? 0,
      isSynced: resolvedStatus == 'synced',
      syncStatus: resolvedStatus,
      isDeleted: map['isDeleted'] == 1 || map['isDeleted'] == true,
    );
  }

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      mongoId: json['_id']?.toString(),
      className: json['className']?.toString() ?? '',
      classId: json['classId']?.toString() ?? '',
      studentsCount: (json['studentsCount'] as num?)?.toInt() ?? 0,
      grade: json['grade']?.toString() ?? '',
      hallNumber: json['hallNumber']?.toString() ?? '',
      classDate: json['classDate']?.toString(),
      startTime: json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      isCancelled: json['isCancelled'] == true ||
          json['isCancelled'] == 1 ||
          json['isCancelled'] == 'true',
      dailyFee: (json['dailyFee'] as num?)?.toDouble() ?? 0,
      isSynced: true,
      syncStatus: 'synced',
      isDeleted: false,
    );
  }

  String get classStatus {
    if (isCancelled) {
      return 'Cancelled';
    }

    if (classDate == null ||
        classDate!.isEmpty ||
        startTime == null ||
        startTime!.isEmpty ||
        endTime == null ||
        endTime!.isEmpty) {
      return 'Not Scheduled';
    }

    try {
      final dateParts = classDate!.split('-');
      final startParts = startTime!.split(':');
      final endParts = endTime!.split(':');

      final classStart = DateTime(
        int.parse(dateParts[0]),
        int.parse(dateParts[1]),
        int.parse(dateParts[2]),
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final classEnd = DateTime(
        int.parse(dateParts[0]),
        int.parse(dateParts[1]),
        int.parse(dateParts[2]),
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      final now = DateTime.now();

      if (now.isBefore(classStart)) {
        return 'Upcoming';
      } else if (now.isBefore(classEnd)) {
        return 'Ongoing';
      } else {
        return 'Completed';
      }
    } catch (e) {
      return 'Not Scheduled';
    }
  }

  ClassModel copyWith({
    int? id,
    String? mongoId,
    String? className,
    String? classId,
    int? studentsCount,
    String? grade,
    String? hallNumber,
    String? classDate,
    String? startTime,
    String? endTime,
    bool? isCancelled,
    double? dailyFee,
    bool? isSynced,
    String? syncStatus,
    bool? isDeleted,
  }) {
    final nextSyncStatus = syncStatus ?? (isSynced == null ? this.syncStatus : (isSynced ? 'synced' : 'pending'));
    final nextIsSynced = isSynced ?? (syncStatus == null ? this.isSynced : (syncStatus == 'synced'));

    return ClassModel(
      id: id ?? this.id,
      mongoId: mongoId ?? this.mongoId,
      className: className ?? this.className,
      classId: classId ?? this.classId,
      studentsCount: studentsCount ?? this.studentsCount,
      grade: grade ?? this.grade,
      hallNumber: hallNumber ?? this.hallNumber,
      classDate: classDate ?? this.classDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isCancelled: isCancelled ?? this.isCancelled,
      dailyFee: dailyFee ?? this.dailyFee,
      isSynced: nextIsSynced,
      syncStatus: nextSyncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
