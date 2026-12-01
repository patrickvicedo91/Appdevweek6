import 'package:flutter/material.dart';
import '../models/dashboard_item.dart';
import '../utils/app_config.dart';

class StatusCard extends StatelessWidget {
  const StatusCard({super.key, required this.item});
  final DashboardItem item;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          side: BorderSide(color: Color(0xFFE1DDDA)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(item.icon, size: 24, color: lpuMaroon),
            const Spacer(),
            Text(item.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(item.description,
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
        ),
      );
}
