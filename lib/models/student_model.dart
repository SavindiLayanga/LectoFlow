class StudentModel {
  final int? id; // local SQLite id
  final String? mongoId;
  final String studentName;
  final String studentId;
  final String email;
  final String phoneNumber;
  final String address;
  final String syncStatus; // synced | pending | failed
  final bool isDeleted;

  StudentModel({
    this.id,
    this.mongoId,
    required this.studentName,
    required this.studentId,
    required this.email,
    required this.phoneNumber,
    required this.address,
    this.syncStatus = 'synced',
    this.isDeleted = false,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id'] ?? ''}'),
      mongoId: json['_id']?.toString() ?? json['mongoId']?.toString(),
      studentName: json['studentName'] ?? '',
      studentId: json['studentId'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      address: json['address'] ?? '',
      syncStatus:
          json['syncStatus']?.toString() ??
          ((json['isSynced'] == 0) ? 'pending' : 'synced'),
      isDeleted: json['isDeleted'] == 1 || json['isDeleted'] == true,
    );
  }

  // For local SQLite rows
  factory StudentModel.fromMap(Map<String, dynamic> map) {
    return StudentModel(
      id: map['id'] is int
          ? map['id'] as int
          : int.tryParse('${map['id'] ?? ''}'),
      mongoId: map['mongoId']?.toString(),
      studentName: map['studentName']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      syncStatus:
          map['syncStatus']?.toString() ??
          ((map['isSynced'] == 0) ? 'pending' : 'synced'),
      isDeleted: map['isDeleted'] == 1 || map['isDeleted'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentName': studentName,
      'studentId': studentId,
      'email': email,
      'phoneNumber': phoneNumber,
      'address': address,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentName': studentName,
      'studentId': studentId,
      'email': email,
      'phoneNumber': phoneNumber,
      'address': address,
      'mongoId': mongoId,
      'isSynced': syncStatus == 'synced' ? 1 : 0,
      'syncStatus': syncStatus,
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  StudentModel copyWith({
    int? id,
    String? mongoId,
    String? studentName,
    String? studentId,
    String? email,
    String? phoneNumber,
    String? address,
    String? syncStatus,
    bool? isDeleted,
  }) {
    return StudentModel(
      id: id ?? this.id,
      mongoId: mongoId ?? this.mongoId,
      studentName: studentName ?? this.studentName,
      studentId: studentId ?? this.studentId,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
