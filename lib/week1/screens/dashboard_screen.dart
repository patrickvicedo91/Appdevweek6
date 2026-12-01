import 'dart:async';
import '../services/dashboard_status_service.dart';
import '../services/platform_status.dart';
import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import '../models/dashboard_item.dart';
import '../widgets/status_card.dart';
import '../widgets/dashboard_tile.dart';
import '../widgets/device_details_view.dart';
import '../widgets/profile_card.dart';
import '../widgets/campus_banner.dart';
import '../widgets/world_clock_card.dart';
import '../widgets/recent_activity_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onApi});
  final VoidCallback? onApi;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  Map<String, String> _status = {};
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
    _timer =
        Timer.periodic(const Duration(seconds: 20), (_) => _refreshStatus());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshStatus();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    if (_checking) return;
    _checking = true;
    final result = await DashboardStatusService().read();
    if (mounted) setState(() => _status = result);
    _checking = false;
  }

  Future<void> _action(BuildContext context, String title) async {
    if (title == 'GPS') {
      final result = await locateDevice();
      if (!context.mounted) return;
      await _refreshStatus();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
      return;
    }
    if (title == 'API' && widget.onApi != null) {
      widget.onApi!();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title == 'Device' ? 'Device Information' : title),
        content: title == 'Device'
            ? const DeviceDetailsView()
            : Text(_status[title] ?? 'Checking...'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      ),
    );
  }

  Widget _label(String number, String title) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 12),
        child: Row(children: [
          Text(number,
              style: const TextStyle(
                  color: lpuMaroon, fontWeight: FontWeight.w800)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final names = ['Network', 'GPS', 'API', 'Storage'];
    final icons = [
      Icons.wifi,
      Icons.location_on_outlined,
      Icons.cloud_outlined,
      Icons.storage_outlined
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 720;
      return SingleChildScrollView(
        padding: EdgeInsets.all(wide ? 32 : 18),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const CampusBanner(),
            _label('01', 'Student Profile'),
            if (wide)
              const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: ProfileCard()),
                    SizedBox(width: 16),
                    Expanded(flex: 2, child: WorldClockCard()),
                  ])
            else ...[
              const ProfileCard(),
              const SizedBox(height: 12),
              const WorldClockCard(),
            ],
            Row(children: [
              Expanded(child: _label('02', 'Dashboard Status')),
              IconButton(
                  tooltip: 'Refresh status',
                  onPressed: _refreshStatus,
                  icon: const Icon(Icons.refresh)),
            ]),
            GridView.count(
              crossAxisCount: constraints.maxWidth > 600 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 130,
              children: [
                for (var i = 0; i < names.length; i++)
                  GestureDetector(
                      onTap: () => _action(context, names[i]),
                      child: StatusCard(
                          item: DashboardItem(
                        title: names[i],
                        icon: icons[i],
                        description: _status[names[i]] ?? 'Checking...',
                      ))),
              ],
            ),
            _label('03', 'Quick Actions'),
            GridView.count(
              crossAxisCount: constraints.maxWidth > 600 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 110,
              children: [
                for (final item in [
                  ('Device', Icons.phone_android),
                  ('API', Icons.cloud_queue),
                  ('GPS', Icons.map_outlined),
                  ('Network', Icons.wifi_tethering),
                ])
                  DashboardTile(
                    item: DashboardItem(
                        title: item.$1, icon: item.$2, description: ''),
                    onTap: () => _action(context, item.$1),
                  ),
              ],
            ),
            _label('04', 'Recent Activity'),
            const RecentActivityCard(),
            const SizedBox(height: 24),
          ]),
        )),
      );
    });
  }
}
