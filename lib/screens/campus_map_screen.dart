import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({super.key, required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  final Map<String, LatLng> _saved = {};
  String _next = 'Home';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final name in ['Home', 'School', 'Workplace']) {
      final lat = prefs.getDouble('week6_map_${name}_lat');
      final lng = prefs.getDouble('week6_map_${name}_lng');
      if (lat != null && lng != null) _saved[name] = LatLng(lat, lng);
    }
    if (mounted) setState(() {});
  }

  Future<void> _place(LatLng point) async {
    final name = _next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('week6_map_${name}_lat', point.latitude);
    await prefs.setDouble('week6_map_${name}_lng', point.longitude);
    if (!mounted) return;
    setState(() => _saved[name] = point);
  }

  @override
  Widget build(BuildContext context) {
    final current = LatLng(widget.latitude, widget.longitude);
    final markers = <Marker>{
      Marker(markerId: const MarkerId('Current'), position: current,
          infoWindow: const InfoWindow(title: 'Current location')),
      for (final entry in _saved.entries)
        Marker(markerId: MarkerId(entry.key), position: entry.value,
            infoWindow: InfoWindow(title: entry.key)),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Long-press the map to set:'),
              DropdownButton<String>(value: _next,
                items: ['Home', 'School', 'Workplace']
                    .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                    .toList(),
                onChanged: (name) { if (name != null) setState(() => _next = name); }),
            ]),
        ),
        Expanded(child: GoogleMap(
          initialCameraPosition: CameraPosition(target: current, zoom: 15),
          markers: markers,
          onLongPress: _place,
        )),
      ]),
    );
  }
}
