import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/student_repository.dart';
import '../utils/app_constants.dart';
import 'student_form_screen.dart';

class StudentRecordsScreen extends StatefulWidget {
  const StudentRecordsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<StudentRecordsScreen> createState() => _StudentRecordsScreenState();
}

class _StudentRecordsScreenState extends State<StudentRecordsScreen> {
  final StudentRepository _repository = StudentRepository();
  final TextEditingController _searchController = TextEditingController();
  List<Student> _students = [];
  bool _loading = true;
  String _courseFilter = 'All Students';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    final students = await _repository.loadStudents();
    if (mounted) {
      setState(() {
        _students = students;
        _loading = false;
      });
    }
  }

  Future<void> _saveStudents() => _repository.saveStudents(_students);

  List<Student> get _visibleStudents {
    final query = _searchController.text.trim().toLowerCase();
    return _students.where((student) {
      final matchesSearch =
          query.isEmpty ||
          student.id.toLowerCase().contains(query) ||
          student.name.toLowerCase().contains(query);
      final matchesCourse =
          _courseFilter == 'All Students' || student.course == _courseFilter;
      return matchesSearch && matchesCourse;
    }).toList();
  }

  Future<void> _addStudent() async {
    final student = await Navigator.push<Student>(
      context,
      MaterialPageRoute(builder: (_) => const StudentFormScreen()),
    );
    if (student == null || !mounted) return;

    if (_students.any((existing) => existing.id == student.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Student ID already exists.')),
      );
      return;
    }

    setState(() => _students.add(student));
    await _saveStudents();
  }

  Future<void> _editStudent(Student student) async {
    final index = _students.indexOf(student);
    final updated = await Navigator.push<Student>(
      context,
      MaterialPageRoute(builder: (_) => StudentFormScreen(student: student)),
    );
    if (updated == null || !mounted) return;

    final duplicate = _students.asMap().entries.any(
      (entry) => entry.key != index && entry.value.id == updated.id,
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Student ID already exists.')),
      );
      return;
    }

    setState(() => _students[index] = updated);
    await _saveStudents();
  }

  Future<void> _deleteStudent(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Delete ${student.name} from the records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _students.remove(student));
    await _saveStudents();
  }

  Future<void> _resetDatabase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Database'),
        content: const Text('Delete ALL student records? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(_students.clear);
    await _saveStudents();
  }

  Widget _studentCard(Student student) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFF5E9EB),
              child: Icon(Icons.person_outline, color: lpuMaroon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text('ID: ${student.id}'),
                  Text(student.course),
                  Text(
                    '${student.yearLevel} • Grade: ${student.grade.toStringAsFixed(1)}',
                  ),
                  Text(student.email),
                  Text(student.contactNumber),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') _editStudent(student);
                if (value == 'delete') _deleteStudent(student);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleStudents = _visibleStudents;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Records'),
        actions: [
          IconButton(
            tooltip: 'Reset Database',
            onPressed: _resetDatabase,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          IconButton(
            tooltip: 'Add Student',
            onPressed: _addStudent,
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addStudent,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search by student ID or name',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: _searchController.clear,
                                  icon: const Icon(Icons.clear),
                                ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: DropdownButtonFormField<String>(
                        initialValue: _courseFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Filter by Course',
                          prefixIcon: Icon(Icons.filter_list),
                          border: OutlineInputBorder(),
                        ),
                        items: ['All Students', ...courseOptions]
                            .map(
                              (course) => DropdownMenuItem(
                                value: course,
                                child: Text(course),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _courseFilter = value!),
                      ),
                    ),
                    Expanded(
                      child: visibleStudents.isEmpty
                          ? const Center(
                              child: Text('No student records found.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              itemCount: visibleStudents.length,
                              itemBuilder: (_, index) =>
                                  _studentCard(visibleStudents[index]),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
