class ClassModel {
    final int? id;
    final String className;
    final String classId;
    final int studentCount;
    final String batchNumber;
    final String hallNumber;

    ClassModel({
        this.id,
        required this.className,
        required this.classId,
        required this.studentCount,
        required this.batchNumber,
        required this.hallNumber,
    });

    Map<String, dynamic> toMap() {
        return {
            'className': className,
            'classId': classId,
            'studentsCount': studentsCount,
            'batchNumber': batchNumber,
            'hallNumber': hallNumber,
        };
    }

    factory ClassModel
}