
class StudentModel {
  final String? mongoId;
  final String studentName;
  final String studentId;
  final String email;
  final String phoneNumber;
  final String address;

  StudentModel({
    this.mongoId,
    required this.studentName,
    required this.studentId,
    required this.email,
    required this.phoneNumber,
    required this.address,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      mongoId: json['_id']?.toString(),
      studentName: json['studentName'] ?? '',
      studentId: json['studentId'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      address: json['address'] ?? '',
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
}
