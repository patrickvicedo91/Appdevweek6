import 'package:flutter/material.dart';

import '../week3/student_dashboard_screen.dart';
import 'student_records_screen.dart';

class ProgressiveStudentsScreen extends StatelessWidget {
  const ProgressiveStudentsScreen({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
        length: 2,
        child: Scaffold(
          body: Column(children: [
            TabBar(tabs: [Tab(text: 'Registration'), Tab(text: 'Student Records')]),
            Expanded(
              child: TabBarView(children: [
                StudentDashboardScreen(),
                StudentRecordsScreen(embedded: true),
              ]),
            ),
          ]),
        ),
      );
}
