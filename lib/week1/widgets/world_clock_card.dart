import 'dart:async';
import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

class WorldClockCard extends StatefulWidget {
  const WorldClockCard({super.key});
  @override
  State<WorldClockCard> createState() => _WorldClockCardState();
}

class _WorldClockCardState extends State<WorldClockCard> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    data.initializeTimeZones();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        elevation: 0,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('WORLD CLOCK',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, letterSpacing: 1)),
                for (final city in [
                  ('Manila', 'Asia/Manila'),
                  ('Tokyo', 'Asia/Tokyo'),
                  ('New York', 'America/New_York')
                ])
                  _clock(city.$1, tz.TZDateTime.now(tz.getLocation(city.$2))),
              ],
            )),
      );
  Widget _clock(String city, tz.TZDateTime now) {
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final time =
        '$hour:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'PM' : 'AM'}';
    return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          Expanded(
              child: Text(city,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(time, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${now.day}/${now.month}/${now.year} · ${now.timeZoneName}',
                style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ]),
        ]));
  }
}
