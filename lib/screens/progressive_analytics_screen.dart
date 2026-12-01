import 'package:flutter/material.dart';

import '../week2/api_dashboard_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';

class ProgressiveAnalyticsScreen extends StatelessWidget {
  const ProgressiveAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
        length: 3,
        child: Scaffold(
          body: Column(children: [
            Material(
              color: Colors.white,
              child: TabBar(tabs: [
                Tab(text: 'Analytics'),
                Tab(text: 'Dashboard'),
                Tab(text: 'API Data'),
              ]),
            ),
            Expanded(
              child: TabBarView(children: [
                AnalyticsScreen(),
                DashboardScreen(),
                ApiDashboardScreen(embedded: true),
              ]),
            ),
          ]),
        ),
      );
}
