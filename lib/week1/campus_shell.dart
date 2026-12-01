import 'package:flutter/material.dart';
import 'screens/dashboard_screen.dart';
import 'utils/app_config.dart';

class CampusSection {
  const CampusSection(this.label, this.icon, this.builder);
  final String label;
  final IconData icon;
  final WidgetBuilder builder;
}

ThemeData campusTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: lpuMaroon),
      scaffoldBackgroundColor: const Color(0xFFF4F2EF),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF4F2EF),
        foregroundColor: Color(0xFF242424),
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(),
      ),
    );

class CampusShell extends StatefulWidget {
  const CampusShell({
    super.key,
    required this.week,
    this.sections = const [],
    this.apiBuilder,
  });
  final int week;
  final List<CampusSection> sections;
  final WidgetBuilder? apiBuilder;

  @override
  State<CampusShell> createState() => _CampusShellState();
}

class _CampusShellState extends State<CampusShell> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final sections = [
      CampusSection(
        'Home',
        Icons.home_outlined,
        (_) => DashboardScreen(
          onApi: widget.sections.length > 1
              ? () => setState(() => _selected = 1)
              : null,
        ),
      ),
      ...widget.sections,
    ];
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: lpuMaroon,
        foregroundColor: Colors.white,
        title: const Text('LPU - CAVITE',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 2)),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Badge(
                label: Text('0'), child: Icon(Icons.notifications_outlined)),
            onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                        title: const Text('Notifications'),
                        content: const Text('No notifications'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'))
                        ])),
          ),
          Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                  child: Text('WEEK 0${widget.week}',
                      style:
                          const TextStyle(fontSize: 12, letterSpacing: 1.5)))),
        ],
      ),
      body: Row(children: [
        if (wide && sections.length > 1)
          NavigationRail(
            extended: true,
            backgroundColor: Colors.white,
            selectedIndex: _selected,
            onDestinationSelected: (index) => setState(() => _selected = index),
            destinations: [
              for (final section in sections)
                NavigationRailDestination(
                    icon: Icon(section.icon), label: Text(section.label)),
            ],
          ),
        Expanded(
            child: KeyedSubtree(
          key: ValueKey(_selected),
          child: sections[_selected].builder(context),
        )),
      ]),
      bottomNavigationBar: !wide && sections.length > 1
          ? NavigationBar(
              selectedIndex: _selected,
              onDestinationSelected: (index) =>
                  setState(() => _selected = index),
              destinations: [
                for (final section in sections)
                  NavigationDestination(
                      icon: Icon(section.icon), label: section.label),
              ],
            )
          : null,
    );
  }
}
