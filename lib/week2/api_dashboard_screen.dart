import 'package:flutter/material.dart';

import '../models/api_user.dart';
import '../services/api_service.dart';
import '../utils/app_constants.dart';

/// Week 2: live LPU information dashboard backed by a REST API.
class ApiDashboardScreen extends StatefulWidget {
  const ApiDashboardScreen({super.key, this.embedded = false});

  /// When true the screen is shown inside a tab, so it has no AppBar of its own.
  final bool embedded;

  @override
  State<ApiDashboardScreen> createState() => _ApiDashboardScreenState();
}

class _ApiDashboardScreenState extends State<ApiDashboardScreen> {
  final _api = ApiService();
  late Future<List<ApiUser>> _users = _api.fetchUsers();

  static const _programmes = [
    ('BSIT-NS', 'Network and Security', 120),
    ('BSIT-WM', 'Web and Mobile Development', 150),
    ('BSCS-DS', 'Data Science', 100),
    ('BSCS-SE', 'Software Engineering', 90),
  ];

  // Challenge 1 in the lab sheet: static mock data.
  static const _faculty = [
    ('Prof. Maria Santos', 'maria.santos@lpu.edu.ph', 'College of Computer Studies', '+63 46 481 4101'),
    ('Prof. Jose Reyes', 'jose.reyes@lpu.edu.ph', 'College of Computer Studies', '+63 46 481 4102'),
    ('Prof. Ana Cruz', 'ana.cruz@lpu.edu.ph', 'College of Engineering', '+63 46 481 4103'),
  ];

  void _refresh() {
    final future = _api.fetchUsers();
    setState(() => _users = future);
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );

  Widget _statCard(IconData icon, String label, String value) => Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: lpuMaroon),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
        ),
      );

  Widget _grid(List<Widget> children, double extent) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: extent,
        children: children,
      );

  Widget _body(List<ApiUser> users) {
    final companies = users.map((u) => u.company).toSet().length;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _title('API Summary'),
      _grid([
        _statCard(Icons.people_outline, 'Total Users', '${users.length}'),
        _statCard(Icons.business_outlined, 'Total Companies', '$companies'),
        _statCard(Icons.email_outlined, 'Total Emails', '${users.where((u) => u.email.contains('@')).length}'),
        _statCard(Icons.phone_outlined, 'Total Contact Numbers', '${users.where((u) => u.phone != 'No phone').length}'),
      ], 110),
      _title('CCS Programme Dashboard'),
      _grid([
        for (final p in _programmes)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.school, color: lpuMaroon),
                Text(p.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(p.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Colors.black54)),
                Text('${p.$3}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const Text('Students', style: TextStyle(fontSize: 11)),
              ]),
            ),
          ),
      ], 130),
      _title('LPU Faculty Directory'),
      for (final f in _faculty)
        Card(
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFF5E9EB), child: Icon(Icons.badge_outlined, color: lpuMaroon)),
            title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.$2), Text(f.$3), Text(f.$4)]),
          ),
        ),
      _title('Online Users (${users.length})'),
      for (final u in users)
        Card(
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFF5E9EB), child: Icon(Icons.person_outline, color: lpuMaroon)),
            title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(u.email), Text(u.phone), Text(u.company)]),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: const Text('LPU Dashboard'), actions: [
                IconButton(tooltip: 'Refresh', onPressed: _refresh, icon: const Icon(Icons.refresh)),
              ]),
        body: FutureBuilder<List<ApiUser>>(
          future: _users,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, color: lpuMaroon, size: 48),
                  const SizedBox(height: 8),
                  const Text('API Error. Check your connection.'),
                  const SizedBox(height: 8),
                  FilledButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                ]),
              );
            }
            return RefreshIndicator(onRefresh: () async => _refresh(), child: _body(snapshot.data ?? const []));
          },
        ),
        floatingActionButton: widget.embedded
            ? FloatingActionButton.small(onPressed: _refresh, child: const Icon(Icons.refresh))
            : null,
      );
}
