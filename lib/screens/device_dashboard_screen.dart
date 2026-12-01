import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_constants.dart';

class _Photo {
  _Photo(this.path, this.name, this.bytes, this.time, this.source);
  final String path, name, source;
  final int bytes;
  final DateTime time;

  Map<String, dynamic> toJson() => {'path': path, 'name': name, 'bytes': bytes, 'time': time.toIso8601String(), 'source': source};
  factory _Photo.fromJson(Map<String, dynamic> j) => _Photo(j['path'] as String, j['name'] as String? ?? '',
      (j['bytes'] as num?)?.toInt() ?? 0, DateTime.tryParse(j['time'] as String? ?? '') ?? DateTime.now(), j['source'] as String? ?? '');
}

class DeviceDashboardScreen extends StatefulWidget {
  const DeviceDashboardScreen({super.key});

  @override
  State<DeviceDashboardScreen> createState() => _DeviceDashboardScreenState();
}

class _DeviceDashboardScreenState extends State<DeviceDashboardScreen> {
  static const _photosKey = 'week5_photos';
  final _picker = ImagePicker();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _saveTimer;

  List<_Photo> _photos = [];
  AccelerometerEvent? _accelerometer;
  GyroscopeEvent? _gyroscope, _previousGyro;
  MagnetometerEvent? _magnetometer;
  double _maxX = 0, _maxY = 0, _maxZ = 0;
  double _gMaxX = 0, _gMaxY = 0, _gMaxZ = 0;
  List<String> _accelLog = [], _gyroLog = [], _directionLog = [];
  DateTime _lastAccelLog = DateTime(2000), _lastGyroLog = DateTime(2000);
  String _lastDirection = '';
  int _movementEvents = 0, _rotationEvents = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _subscriptions.add(accelerometerEventStream(samplingPeriod: SensorInterval.normalInterval).listen((event) {
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _accelerometer = event;
        _movementEvents++;
        _maxX = math.max(_maxX, event.x.abs());
        _maxY = math.max(_maxY, event.y.abs());
        _maxZ = math.max(_maxZ, event.z.abs());
        if (now.difference(_lastAccelLog).inSeconds >= 2) {
          _lastAccelLog = now;
          _push(_accelLog, '${_clock(now)}  X ${event.x.toStringAsFixed(2)}  Y ${event.y.toStringAsFixed(2)}  Z ${event.z.toStringAsFixed(2)}');
        }
      });
    }));
    _subscriptions.add(gyroscopeEventStream(samplingPeriod: SensorInterval.normalInterval).listen((event) {
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _previousGyro = _gyroscope;
        _gyroscope = event;
        _rotationEvents++;
        _gMaxX = math.max(_gMaxX, event.x.abs());
        _gMaxY = math.max(_gMaxY, event.y.abs());
        _gMaxZ = math.max(_gMaxZ, event.z.abs());
        if (now.difference(_lastGyroLog).inSeconds >= 2) {
          _lastGyroLog = now;
          _push(_gyroLog, '${_clock(now)}  X ${event.x.toStringAsFixed(2)}  Y ${event.y.toStringAsFixed(2)}  Z ${event.z.toStringAsFixed(2)}');
        }
      });
    }));
    _subscriptions.add(magnetometerEventStream(samplingPeriod: SensorInterval.normalInterval).listen((event) {
      if (!mounted) return;
      setState(() {
        _magnetometer = event;
        final dir = _compass(event).split(' ').first;
        if (dir != _lastDirection) {
          _lastDirection = dir;
          _push(_directionLog, '${_clock(DateTime.now())}  ${_compass(event)}');
        }
      });
    }));
    _saveTimer = Timer.periodic(const Duration(seconds: 10), (_) => _saveSensors());
  }

  String _clock(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

  void _push(List<String> log, String entry) {
    log.insert(0, entry);
    if (log.length > 10) log.removeLast();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_photosKey);
    var photos = <_Photo>[];
    if (raw != null) {
      try {
        photos = (jsonDecode(raw) as List).map((e) => _Photo.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _photos = photos;
      _accelLog = prefs.getStringList('week5_accel_log') ?? [];
      _gyroLog = prefs.getStringList('week5_gyro_log') ?? [];
      _directionLog = prefs.getStringList('week5_direction_log') ?? [];
      _maxX = prefs.getDouble('week5_max_x') ?? 0;
      _maxY = prefs.getDouble('week5_max_y') ?? 0;
      _maxZ = prefs.getDouble('week5_max_z') ?? 0;
      _gMaxX = prefs.getDouble('week5_gmax_x') ?? 0;
      _gMaxY = prefs.getDouble('week5_gmax_y') ?? 0;
      _gMaxZ = prefs.getDouble('week5_gmax_z') ?? 0;
    });
  }

  Future<void> _saveSensors() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('week5_accel_log', _accelLog);
    await prefs.setStringList('week5_gyro_log', _gyroLog);
    await prefs.setStringList('week5_direction_log', _directionLog);
    await prefs.setDouble('week5_max_x', _maxX);
    await prefs.setDouble('week5_max_y', _maxY);
    await prefs.setDouble('week5_max_z', _maxZ);
    await prefs.setDouble('week5_gmax_x', _gMaxX);
    await prefs.setDouble('week5_gmax_y', _gMaxY);
    await prefs.setDouble('week5_gmax_z', _gMaxZ);
  }

  Future<void> _savePhotos() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_photosKey, jsonEncode(_photos.map((p) => p.toJson()).toList()));
  }

  Future<void> _addPhotos(List<XFile> files, String source) async {
    final added = <_Photo>[];
    for (final file in files) {
      var size = 0;
      try { size = await file.length(); } catch (_) {}
      added.add(_Photo(file.path, file.name, size, DateTime.now(), source));
    }
    if (!mounted || added.isEmpty) return;
    setState(() => _photos = [...added.reversed, ..._photos]);
    await _savePhotos();
  }

  Future<void> _takePhoto() async {
    try {
      final image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (image != null) await _addPhotos([image], 'Camera');
    } catch (_) {
      _message('Camera is unavailable or permission was denied.');
    }
  }

  Future<void> _selectPhotos() async {
    try {
      final images = await _picker.pickMultiImage(imageQuality: 85);
      await _addPhotos(images, 'Gallery');
    } catch (_) {
      _message('Gallery is unavailable or permission was denied.');
    }
  }

  Future<void> _removePhoto(_Photo photo) async {
    setState(() => _photos.remove(photo));
    await _savePhotos();
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveSensors();
    for (final subscription in _subscriptions) { subscription.cancel(); }
    super.dispose();
  }

  String _value(double? value) => value?.toStringAsFixed(2) ?? 'Unavailable';

  String _compass(MagnetometerEvent value) {
    final heading = (math.atan2(value.y, value.x) * 180 / math.pi + 360) % 360;
    final h = heading.toStringAsFixed(0);
    if (heading >= 315 || heading < 45) return 'N • $h°';
    if (heading < 135) return 'E • $h°';
    if (heading < 225) return 'S • $h°';
    return 'W • $h°';
  }

  String _size(int bytes) => bytes >= 1048576 ? '${(bytes / 1048576).toStringAsFixed(2)} MB' : '${(bytes / 1024).toStringAsFixed(1)} KB';

  String _stamp(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} ${_clock(t)}';

  Widget _thumb(_Photo photo) {
    final image = kIsWeb ? Image.network(photo.path, fit: BoxFit.cover) : Image.file(File(photo.path), fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined));
    return ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 56, height: 56, child: image));
  }

  @override
  Widget build(BuildContext context) {
    final latest = _photos.isEmpty ? null : _photos.first;
    final gyro = _gyroscope, prev = _previousGyro;
    String delta(double? now, double? before) => now == null || before == null ? '-' : (now - before).toStringAsFixed(2);
    return Scaffold(
      appBar: AppBar(title: const Text('Device Dashboard')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(onPressed: _takePhoto, icon: const Icon(Icons.camera_alt_outlined), label: const Text('Take Photo')),
          OutlinedButton.icon(onPressed: _selectPhotos, icon: const Icon(Icons.photo_library_outlined), label: const Text('Select Photos')),
        ]),
        const SizedBox(height: 12),
        if (latest != null) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Latest Image', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(height: 200, width: double.infinity,
              child: kIsWeb ? Image.network(latest.path, fit: BoxFit.cover) : Image.file(File(latest.path), fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined))))),
          const SizedBox(height: 8),
          Text('Name: ${latest.name}'),
          Text('Size: ${_size(latest.bytes)}'),
          Text('Source: ${latest.source}'),
          Text('Captured: ${_stamp(latest.time)}'),
        ]))),
        _sensorCard('Accelerometer', Icons.speed, _accelerometer != null, [
          'X: ${_value(_accelerometer?.x)}', 'Y: ${_value(_accelerometer?.y)}', 'Z: ${_value(_accelerometer?.z)}',
          'Highest X / Y / Z: ${_maxX.toStringAsFixed(2)} / ${_maxY.toStringAsFixed(2)} / ${_maxZ.toStringAsFixed(2)}',
          'Movement history (saved):', ..._logLines(_accelLog),
        ]),
        _sensorCard('Gyroscope', Icons.threesixty, gyro != null, [
          'X: ${_value(gyro?.x)}', 'Y: ${_value(gyro?.y)}', 'Z: ${_value(gyro?.z)}',
          'Previous X / Y / Z: ${_value(prev?.x)} / ${_value(prev?.y)} / ${_value(prev?.z)}',
          'Change X / Y / Z: ${delta(gyro?.x, prev?.x)} / ${delta(gyro?.y, prev?.y)} / ${delta(gyro?.z, prev?.z)}',
          'Maximum X / Y / Z: ${_gMaxX.toStringAsFixed(2)} / ${_gMaxY.toStringAsFixed(2)} / ${_gMaxZ.toStringAsFixed(2)}',
          'Rotation log (saved):', ..._logLines(_gyroLog),
        ]),
        _sensorCard('Compass', Icons.explore_outlined, _magnetometer != null, [
          'Direction: ${_magnetometer == null ? 'Unavailable' : _compass(_magnetometer!)}',
          'X: ${_value(_magnetometer?.x)}', 'Y: ${_value(_magnetometer?.y)}', 'Z: ${_value(_magnetometer?.z)}',
          'Direction history (saved):', ..._logLines(_directionLog),
        ]),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.monitor_heart_outlined, color: lpuMaroon), SizedBox(width: 8), Text('Sensor Status & Activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))]),
          const Divider(),
          const Text('Camera: Active'),
          Text('Accelerometer: ${_accelerometer != null ? 'Active' : 'Unavailable'}'),
          Text('Gyroscope: ${_gyroscope != null ? 'Active' : 'Unavailable'}'),
          Text('Compass: ${_magnetometer != null ? 'Active' : 'Unavailable'}'),
          const SizedBox(height: 6),
          Text('Photos stored: ${_photos.length}'),
          Text('Movement readings this session: $_movementEvents'),
          Text('Rotation readings this session: $_rotationEvents'),
          Text('Direction changes logged: ${_directionLog.length}'),
        ]))),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Last 3 Images', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ..._photos.take(3).map((photo) => Card(child: ListTile(
            leading: _thumb(photo),
            title: Text(photo.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${_size(photo.bytes)} • ${photo.source} • ${_stamp(photo.time)}'),
            trailing: IconButton(tooltip: 'Remove', onPressed: () => _removePhoto(photo), icon: const Icon(Icons.delete_outline)),
          ))),
        ],
      ]),
    );
  }

  List<String> _logLines(List<String> log) =>
      log.isEmpty ? ['No readings yet.'] : log.take(5).toList();

  Widget _sensorCard(String title, IconData icon, bool live, List<String> values) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: lpuMaroon), const SizedBox(width: 8), Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)), const Spacer(),
        Text(live ? 'LIVE' : 'NO DATA', style: TextStyle(color: live ? Colors.green : Colors.grey, fontWeight: FontWeight.w700))]),
      const Divider(),
      ...values.map((value) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(value))),
    ])),
  );
}
