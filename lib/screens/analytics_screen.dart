import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/student_repository.dart';
import '../utils/app_constants.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<Student> _students = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await StudentRepository().loadStudents();
    if (mounted) setState(() => _students = value);
  }

  @override
  Widget build(BuildContext context) {
    final average = _students.isEmpty ? 0.0 : _students.fold<double>(0, (sum, item) => sum + item.grade) / _students.length;
    final top = _students.isEmpty ? null : _students.reduce((a, b) => a.grade >= b.grade ? a : b);
    final courses = <String, int>{};
    for (final student in _students) {
      courses.update(student.course, (value) => value + 1, ifAbsent: () => 1);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics'), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Student Overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: lpuMaroon)),
            const SizedBox(height: 12),
            _metric('Total Students', '${_students.length}', Icons.people_outline),
            _metric('Average Grade', average.toStringAsFixed(1), Icons.calculate_outlined),
            _metric('Top Performer', top?.name ?? 'None', Icons.emoji_events_outlined),
            const SizedBox(height: 12),
            const Text('Students by Course', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (courses.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('No student data yet.')))
            else
              ...courses.entries.map((entry) => Card(child: ListTile(
                leading: const Icon(Icons.school_outlined, color: lpuMaroon),
                title: Text(entry.key),
                trailing: Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ))),
          ],
        ),
      ),
    );
  }

  Widget _metric(String title, String value, IconData icon) => Card(
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFF5E9EB), child: Icon(icon, color: lpuMaroon)),
      title: Text(title),
      trailing: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 180), child: Text(value, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
    ),
  );
}
