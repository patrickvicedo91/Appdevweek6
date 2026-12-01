import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/student.dart';

class StudentRepository {
  static const _studentsKey = 'week4_students';

  Future<List<Student>> loadStudents() async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(_studentsKey);
    if (savedData == null || savedData.isEmpty) return [];

    try {
      final decoded = jsonDecode(savedData);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Student.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveStudents(List<Student> students) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      students.map((student) => student.toJson()).toList(),
    );
    await preferences.setString(_studentsKey, encoded);
  }
}
