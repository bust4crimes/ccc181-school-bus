/// A passwordless student account returned by `POST /students/login`.
///
/// The backend documents snake_case keys (`student_id`, `first_name`, ...),
/// while some deployments/proxies may serialize camelCase. Parse both so the
/// app is resilient either way.
class Student {
  final int id;
  final String studentId;
  final String firstName;
  final String lastName;
  final String fullName;
  final DateTime? createdAt;
  final bool isNew;

  const Student({
    required this.id,
    required this.studentId,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    this.createdAt,
    this.isNew = false,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    final idVal = json['id'] ?? 0;
    final id = idVal is int ? idVal : int.tryParse(idVal.toString()) ?? 0;

    final studentId = (json['student_id'] ?? json['studentId'] ?? '') as String;
    final firstName = (json['first_name'] ?? json['firstName'] ?? '') as String;
    final lastName = (json['last_name'] ?? json['lastName'] ?? '') as String;
    final fullFromJson = (json['full_name'] ?? json['fullName'] ?? '') as String;
    final fullName = fullFromJson.isNotEmpty
        ? fullFromJson
        : [firstName, lastName].where((p) => p.isNotEmpty).join(' ');

    DateTime? createdAt;
    final createdVal = json['created_at'] ?? json['createdAt'];
    if (createdVal is String && createdVal.isNotEmpty) {
      createdAt = DateTime.tryParse(createdVal);
    }

    final isNewVal = json['is_new'] ?? json['isNew'] ?? false;
    final isNew = isNewVal is bool
        ? isNewVal
        : isNewVal.toString().toLowerCase() == 'true';

    return Student(
      id: id,
      studentId: studentId,
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      createdAt: createdAt,
      isNew: isNew,
    );
  }
}
