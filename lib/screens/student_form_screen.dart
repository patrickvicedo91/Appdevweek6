import 'package:flutter/material.dart';

import '../models/student.dart';
import '../utils/app_constants.dart';

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.student});

  final Student? student;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _gradeController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;
  String? _course;
  String? _yearLevel;

  bool get _editing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _idController = TextEditingController(text: student?.id ?? '');
    _nameController = TextEditingController(text: student?.name ?? '');
    _gradeController = TextEditingController(
      text: student?.grade.toStringAsFixed(1) ?? '',
    );
    _emailController = TextEditingController(text: student?.email ?? '');
    _contactController = TextEditingController(
      text: student?.contactNumber ?? '',
    );
    _course = student?.course;
    _yearLevel = student?.yearLevel;
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _gradeController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required field';
    return null;
  }

  String? _gradeValidator(String? value) {
    final requiredMessage = _required(value);
    if (requiredMessage != null) return requiredMessage;
    final grade = double.tryParse(value!);
    if (grade == null || grade < 0 || grade > 100) {
      return 'Enter a grade from 0 to 100';
    }
    return null;
  }

  String? _emailValidator(String? value) {
    final requiredMessage = _required(value);
    if (requiredMessage != null) return requiredMessage;
    if (!value!.contains('@') || !value.contains('.')) {
      return 'Enter a valid email address';
    }
    return null;
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete all required fields.')),
      );
      return;
    }

    Navigator.pop(
      context,
      Student(
        id: _idController.text.trim(),
        name: _nameController.text.trim(),
        course: _course!,
        grade: double.parse(_gradeController.text.trim()),
        email: _emailController.text.trim(),
        yearLevel: _yearLevel!,
        contactNumber: _contactController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Student' : 'Add Student')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _idController,
                  decoration: _decoration('Student ID', Icons.badge_outlined),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: _decoration('Student Name', Icons.person_outline),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _course,
                  isExpanded: true,
                  decoration: _decoration('Course', Icons.school_outlined),
                  items: courseOptions
                      .map(
                        (course) => DropdownMenuItem(
                          value: course,
                          child: Text(course),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _course = value),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _gradeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _decoration('Grade', Icons.grade_outlined),
                  validator: _gradeValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoration('Email', Icons.email_outlined),
                  validator: _emailValidator,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _yearLevel,
                  decoration: _decoration(
                    'Year Level',
                    Icons.calendar_month_outlined,
                  ),
                  items: yearLevelOptions
                      .map(
                        (year) =>
                            DropdownMenuItem(value: year, child: Text(year)),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _yearLevel = value),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration: _decoration(
                    'Contact Number',
                    Icons.phone_outlined,
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: lpuMaroon,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_editing ? 'Save Changes' : 'Add Student'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
