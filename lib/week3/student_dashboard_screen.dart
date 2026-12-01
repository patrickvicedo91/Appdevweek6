import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/student_repository.dart';
import '../utils/app_constants.dart';
import 'about_lpu_screen.dart';
import 'registration_form_screen.dart';
import 'summary_screen.dart';

/// Week 3: LPU Student Information dashboard (cards, registration, stored data).
class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _totalStudents = 0;
  Map<String, String> _saved = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final students = await StudentRepository().loadStudents();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _totalStudents = students.length;
      _saved = {
        for (final key in ['student_name', 'student_id', 'student_program'])
          if (prefs.getString(key) != null) key: prefs.getString(key)!,
      };
    });
  }

  Future<void> _register() async {
    final data = await Navigator.push<RegistrationData>(
      context,
      MaterialPageRoute(builder: (_) => const RegistrationFormScreen()),
    );
    if (data == null || !mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SummaryScreen(data: data)),
    );
    await _load();
  }

  Widget _card(IconData icon, String title, String value) => Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(backgroundColor: const Color(0xFFF5E9EB), child: Icon(icon, color: lpuMaroon)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Phone: cards stacked vertically. Tablet: cards side by side.
    final width = MediaQuery.of(context).size.width;
    final cards = [
      _card(Icons.people, 'Total Students', '$_totalStudents'),
      _card(Icons.school, 'Active Programs', '${courseOptions.length}'),
      _card(Icons.location_city, 'Campus', 'LPU Cavite • 1st Semester'),
    ];
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            const Expanded(
              child: Text('LPU Student Information',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: lpuMaroon)),
            ),
            IconButton(
              tooltip: 'About LPU',
              icon: const Icon(Icons.info_outline, color: lpuMaroon),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutLpuScreen())),
            ),
          ]),
          const SizedBox(height: 8),
          if (width >= 700)
            Row(children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ])
          else
            for (final card in cards) Padding(padding: const EdgeInsets.only(bottom: 10), child: card),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: lpuMaroon, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _register,
            icon: const Icon(Icons.app_registration),
            label: const Text('Register Student'),
          ),
          const SizedBox(height: 20),
          const Text('Stored Data Retrieval', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_saved.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No registration saved yet.')))
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Name: ${_saved['student_name'] ?? '-'}'),
                  Text('Student ID: ${_saved['student_id'] ?? '-'}'),
                  Text('Program: ${_saved['student_program'] ?? '-'}'),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}
