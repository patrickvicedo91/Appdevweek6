import 'package:flutter/material.dart';

import '../utils/app_constants.dart';

class RegistrationData {
  const RegistrationData({
    required this.name,
    required this.id,
    required this.email,
    required this.program,
    required this.year,
    this.contact = '',
    this.address = '',
  });

  final String name, id, email, program, year, contact, address;

  String get exportText => 'STUDENT INFORMATION\n\n'
      'Name: $name\n'
      'ID: $id\n'
      'Program: $program\n'
      'Year: $year\n'
      'Email: $email\n'
      'Contact: ${contact.isEmpty ? '-' : contact}\n'
      'Address: ${address.isEmpty ? '-' : address}\n';
}

class RegistrationFormScreen extends StatefulWidget {
  const RegistrationFormScreen({super.key});

  @override
  State<RegistrationFormScreen> createState() => _RegistrationFormScreenState();
}

class _RegistrationFormScreenState extends State<RegistrationFormScreen> {
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _email = TextEditingController();
  final _contact = TextEditingController();
  final _address = TextEditingController();
  String? _program;
  String? _year;

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _email.dispose();
    _contact.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty ||
        _id.text.trim().isEmpty ||
        _email.text.trim().isEmpty ||
        _program == null ||
        _year == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields.')),
      );
      return;
    }
    if (!_email.text.contains('@') || !_email.text.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address.')),
      );
      return;
    }
    Navigator.pop(
      context,
      RegistrationData(
        name: _name.text.trim(),
        id: _id.text.trim(),
        email: _email.text.trim(),
        program: _program!,
        year: _year!,
        contact: _contact.text.trim(),
        address: _address.text.trim(),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon), border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Student Registration')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextField(controller: _name, decoration: _dec('Student Name *', Icons.person_outline)),
              const SizedBox(height: 12),
              TextField(controller: _id, decoration: _dec('Student ID *', Icons.badge_outlined)),
              const SizedBox(height: 12),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: _dec('Email Address *', Icons.email_outlined)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _program,
                isExpanded: true,
                decoration: _dec('Program *', Icons.school_outlined),
                items: courseOptions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _program = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _year,
                decoration: _dec('Year Level *', Icons.calendar_month_outlined),
                items: yearLevelOptions.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                onChanged: (v) => setState(() => _year = v),
              ),
              const SizedBox(height: 12),
              TextField(controller: _contact, keyboardType: TextInputType.phone, decoration: _dec('Contact Number (optional)', Icons.phone_outlined)),
              const SizedBox(height: 12),
              TextField(controller: _address, decoration: _dec('Address (optional)', Icons.home_outlined)),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: lpuMaroon, padding: const EdgeInsets.symmetric(vertical: 15)),
                onPressed: _submit,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Continue to Summary'),
              ),
            ]),
          ),
        ),
      );
}
