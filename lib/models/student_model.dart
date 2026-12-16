class StudentModel{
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

    factory StudenModel.fromJson(Map<String, synamic> json) {
        return StudentModel(
            mongoId: json['_id'] as String?,
            studentName: json['studentName'] as String,
            studentId: json['studentId'] as String,
            email: json['email'] as String,
            phoneNumber: json['phoneNumber'] as String,
            address: json['address'] as String,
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