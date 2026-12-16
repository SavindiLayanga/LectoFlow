class ClassModel {
  final int? id;
  final String? mongoId;
  final String className;
  final String classId;
  final int studentsCount;
  final String batchNumber;
  final String hallNumber;
  final String? classDate;
  final String? startTime;
  final String? endTime;
  final bool isCancelled;
  final double dailyFee;

  ClassModel({
    this.id,
    this.mongoId,
    required this.className,
    required this.classId,
    required this.studentsCount,
    required this.batchNumber,
    required this.hallNumber,
    this.classDate,
    this.startTime,
    this.endTime,
    this.isCancelled = false,
    this.dailyFee = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'mongoId': mongoId,
      'className': className,
      'classId': classId,
      'studentsCount': studentsCount,
      'batchNumber': batchNumber,
      'hallNumber': hallNumber,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'isCancelled': isCancelled ? 1 : 0,
      'dailyFee': dailyFee,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'classId': classId,
      'studentsCount': studentsCount,
      'batchNumber': batchNumber,
      'hallNumber': hallNumber,
      'classDate': classDate,
      'startTime': startTime,
      'endTime': endTime,
      'dailyFee': dailyFee,
    };
  }

  factory ClassModel.fromMap(Map<String, dynamic> map) {
    return ClassModel(
      id: map['id'] as int?,
      mongoId: map['mongoId'] as String?,
      className: map['className'] as String,
      classId: map['classId'] as String,
      studentsCount: map['studentsCount'] as int,
      batchNumber: map['batchNumber'] as String,
      hallNumber: map['hallNumber'] as String,
      classDate: map['classDate'] as String?,
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isCancelled: map['isCancelled'] == 1 ||
          map['isCancelled'] == true,
      dailyFee: (map['dailyFee'] as num?)?.toDouble() ?? 0,
    );
  }

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      mongoId: json['_id'] as String?,
      className: json['className'] as String,
      classId: json['classId'] as String,
      studentsCount: (json['studentsCount'] as num?)?.toInt() ?? 0,
      batchNumber: json['batchNumber'] as String,
      hallNumber: json['hallNumber'] as String,
      classDate: json['classDate'] as String?,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      isCancelled: json['isCancelled'] == true ||
          json['isCancelled'] == 1 ||
          json['isCancelled'] == 'true',
      dailyFee: (json['dailyFee'] as num?)?.toDouble() ?? 0,
    );
  }

  ClassModel copyWith({
    String? mongoId,
    double? dailyFee,
  }) {
    return ClassModel(
      id: id,
      mongoId: mongoId ?? this.mongoId,
      className: className,
      classId: classId,
      studentsCount: studentsCount,
      batchNumber: batchNumber,
      hallNumber: hallNumber,
      classDate: classDate,
      startTime: startTime,
      endTime: endTime,
      isCancelled: isCancelled,
      dailyFee: dailyFee ?? this.dailyFee,
    );
  }
}
