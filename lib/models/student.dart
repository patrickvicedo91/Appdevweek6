class Student {
  const Student({
    required this.id,
    required this.name,
    required this.course,
    required this.grade,
    required this.email,
    required this.yearLevel,
    required this.contactNumber,
  });

  final String id;
  final String name;
  final String course;
  final double grade;
  final String email;
  final String yearLevel;
  final String contactNumber;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'course': course,
    'grade': grade,
    'email': email,
    'yearLevel': yearLevel,
    'contactNumber': contactNumber,
  };

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      course: json['course']?.toString() ?? '',
      grade: (json['grade'] as num?)?.toDouble() ?? 0,
      email: json['email']?.toString() ?? '',
      yearLevel: json['yearLevel']?.toString() ?? '',
      contactNumber: json['contactNumber']?.toString() ?? '',
    );
  }
}
