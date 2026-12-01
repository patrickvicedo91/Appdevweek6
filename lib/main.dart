import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_config.dart';
import 'week2/api_dashboard_screen.dart';
import 'week1/campus_shell.dart';

import 'screens/biometric_gate.dart';
import 'screens/progressive_analytics_screen.dart';
import 'screens/connected_dashboard_screen.dart';
import 'screens/device_dashboard_screen.dart';
import 'screens/progressive_students_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: campusFirebaseOptions);
  } catch (_) {
    // The local dashboard remains available while offline.
  }
  runApp(const LpuWeek6App());
}

class LpuWeek6App extends StatelessWidget {
  const LpuWeek6App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'LPU Campus / Week 6',
        debugShowCheckedModeBanner: false,
        theme: campusTheme().copyWith(
          // Five bottom tabs are tight on a phone; a slightly smaller label
          // keeps "Connected" on one line instead of wrapping the last letter.
          navigationBarTheme: const NavigationBarThemeData(
            labelTextStyle: WidgetStatePropertyAll(
              TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 0),
            ),
          ),
        ),
        home: BiometricGate(child: CampusShell(
          week: 6,
          apiBuilder: (_) => const ApiDashboardScreen(),
          sections: [
            CampusSection('Analytics', Icons.analytics_outlined, (_) => const ProgressiveAnalyticsScreen()),
            CampusSection('Students', Icons.school_outlined, (_) => const ProgressiveStudentsScreen()),
            CampusSection('Device', Icons.sensors_outlined, (_) => const DeviceDashboardScreen()),
            CampusSection('Connected', Icons.hub_outlined, (_) => const ConnectedDashboardScreen()),
          ],
        )),
      );
}
