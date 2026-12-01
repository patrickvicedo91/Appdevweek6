import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_constants.dart';
import 'registration_form_screen.dart';

/// Shows the entered information, saves the key fields locally
/// (SharedPreferences).
class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.data});

  final RegistrationData data;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _saved = false;

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_name', widget.data.name);
    await prefs.setString('student_id', widget.data.id);
    await prefs.setString('student_program', widget.data.program);
    if (mounted) setState(() => _saved = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to local storage.')));
    }
  }

  Widget _row(IconData icon, String title, String value) => Card(
        child: ListTile(leading: Icon(icon, color: lpuMaroon), title: Text(title), subtitle: Text(value.isEmpty ? '-' : value)),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Scaffold(
      appBar: AppBar(title: const Text('Summary')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            _row(Icons.person_outline, 'Name', d.name),
            _row(Icons.badge_outlined, 'Student ID', d.id),
            _row(Icons.school_outlined, 'Program', d.program),
            _row(Icons.calendar_month_outlined, 'Year Level', d.year),
            _row(Icons.email_outlined, 'Email', d.email),
            _row(Icons.phone_outlined, 'Contact Number', d.contact),
            _row(Icons.home_outlined, 'Address', d.address),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: Text(_saved ? 'Saved locally' : 'Save to local storage')),
          ]),
        ),
      ),
    );
  }
}
