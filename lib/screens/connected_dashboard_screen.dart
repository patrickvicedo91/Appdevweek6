import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/app_constants.dart';
import 'biometric_gate.dart';
import 'campus_map_screen.dart';

class ConnectedDashboardScreen extends StatefulWidget {
  const ConnectedDashboardScreen({super.key});

  @override
  State<ConnectedDashboardScreen> createState() =>
      _ConnectedDashboardScreenState();
}

class _ConnectedDashboardScreenState extends State<ConnectedDashboardScreen> {
  final _notifications = FlutterLocalNotificationsPlugin();
  late final Future<void> _notificationsReady;
  bool _notificationsInitialized = false;
  final _auth = LocalAuthentication();
  final _taskController = TextEditingController();
  Position? _position;
  String _locationStatus = 'Tap Locate to retrieve your position';
  List<Map<String, dynamic>> _tasks = [];
  DateTime? _lastLogin;
  int _notificationsSent = 0;
  int _authenticationAttempts = 0;
  CollectionReference<Map<String, dynamic>>? _cloudTasks;
  String _syncStatus = 'Connecting to cloud';
  DateTime? _lastSync;
  String _uid = '';
  String _device = 'Unknown device';
  int _visitsToday = 0;
  int _tasksDone = 0;
  List<BiometricType> _biometrics = [];
  String _accessStatus = 'Not verified';

  @override
  void initState() {
    super.initState();
    _notificationsReady = _initializeNotifications();
    _initialize();
  }

  Future<void> _initializeNotifications() async {
    if (kIsWeb) return;
    try {
      await _notifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          'lpu_reminders',
          'Campus Reminders',
          description: 'Study, assignment, and campus reminders',
          importance: Importance.high,
        ),
      );
      _notificationsInitialized = android != null;
    } catch (_) {
      _notificationsInitialized = false;
    }
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _loadVisits(prefs);
    _loadBiometrics();
    try {
      final info = await const MethodChannel('lpu.campus/device')
          .invokeMethod<Map<dynamic, dynamic>>('getDevice');
      if (info != null && mounted) {
        setState(
          () => _device =
              '${info['manufacturer']} ${info['model']} (Android ${info['release']})',
        );
      }
    } catch (_) {
      // Device details are only available on the Android build.
    }
    final raw = prefs.getString('week6_tasks');
    final decoded = raw == null
        ? <dynamic>[]
        : jsonDecode(raw) as List<dynamic>;
    if (mounted) {
      setState(() {
        _tasks = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        final savedLogin = prefs.getString('week6_last_login');
        _lastLogin = savedLogin == null ? null : DateTime.tryParse(savedLogin);
        _notificationsSent = prefs.getInt('week6_notifications') ?? 0;
        _authenticationAttempts = prefs.getInt('week6_auth_attempts') ?? 0;
      });
    }
    await _connectCloud(prefs);
  }

  Future<void> _connectCloud(SharedPreferences prefs) async {
    if (Firebase.apps.isEmpty) {
      if (mounted) {
        setState(() => _syncStatus = 'Cloud unavailable; local tasks only');
      }
      return;
    }
    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
      if (user == null) throw StateError('Anonymous sign-in failed');
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks');
      final first = await collection.limit(1).get();
      if (first.docs.isEmpty &&
          !(prefs.getBool('week6_tasks_migrated') ?? false) &&
          _tasks.isNotEmpty) {
        for (final task in _tasks) {
          await collection.add({
            'title': task['title'],
            'done': task['done'] == true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await prefs.setBool('week6_tasks_migrated', true);
      }
      if (mounted) {
        setState(() {
          _cloudTasks = collection;
          _syncStatus = 'Cloud connected';
          _uid = user.uid;
        });
      }
      await _syncStats();
    } catch (_) {
      if (mounted) {
        setState(() => _syncStatus = 'Cloud unavailable; local tasks only');
      }
    }
  }

  Future<void> _locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(() => _locationStatus = 'Location services are disabled');
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() => _locationStatus = 'Location permission was denied');
      return;
    }
    final position = await Geolocator.getCurrentPosition();
    if (mounted) {
      setState(() {
        _position = position;
        _locationStatus = 'Location updated';
      });
    }
    await _recordVisit();
  }

  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  void _loadVisits(SharedPreferences prefs) {
    final parts = (prefs.getString('week6_visits') ?? '').split(':');
    _visitsToday = parts.length == 2 && parts[0] == _today
        ? int.tryParse(parts[1]) ?? 0
        : 0;
  }

  Future<void> _recordVisit() async {
    final prefs = await SharedPreferences.getInstance();
    _loadVisits(prefs);
    if (mounted) setState(() => _visitsToday++);
    await prefs.setString('week6_visits', '$_today:$_visitsToday');
    await _syncStats();
  }

  /// Recomputes the analytics numbers and stores them in Firestore
  /// (users/{uid}/stats/summary).
  Future<void> _syncStats() async {
    final prefs = await SharedPreferences.getInstance();
    var done = _tasks.where((task) => task['done'] == true).length;
    final cloud = _cloudTasks;
    if (cloud != null) {
      try {
        done =
            (await cloud.where('done', isEqualTo: true).count().get()).count ??
            done;
      } catch (_) {}
    }
    final savedLogin = prefs.getString('week6_last_login');
    if (mounted) {
      setState(() {
        _tasksDone = done;
        _notificationsSent =
            prefs.getInt('week6_notifications') ?? _notificationsSent;
        _authenticationAttempts =
            prefs.getInt('week6_auth_attempts') ?? _authenticationAttempts;
        _lastLogin = savedLogin == null
            ? _lastLogin
            : DateTime.tryParse(savedLogin);
      });
    }
    if (_uid.isEmpty || Firebase.apps.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('stats')
          .doc('summary')
          .set({
            'locationVisitsToday': _visitsToday,
            'visitsDate': _today,
            'tasksCompleted': done,
            'notificationsSent': _notificationsSent,
            'authenticationAttempts': _authenticationAttempts,
            'syncStatus': _syncStatus,
            'lastSync': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (mounted) setState(() => _lastSync = DateTime.now());
    } catch (_) {
      if (mounted) {
        setState(() => _syncStatus = 'Cloud unavailable; local tasks only');
      }
    }
  }

  Future<void> _openMap() async {
    if (_position == null) await _locate();
    final position = _position;
    if (position == null) return;
    if (!mounted) return;
    if (kIsWeb) {
      await launchUrl(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}',
        ),
        mode: LaunchMode.externalApplication,
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampusMapScreen(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      ),
    );
  }

  Future<void> _launch(String uri) async {
    if (!await launchUrl(Uri.parse(uri))) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This action is not available on the device.'),
          ),
        );
      }
    }
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('week6_tasks', jsonEncode(_tasks));
  }

  Future<void> _addTask() async {
    final value = _taskController.text.trim();
    if (value.isEmpty) return;
    _taskController.clear();
    if (_cloudTasks != null) {
      try {
        await _cloudTasks!.add({
          'title': value,
          'done': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      } catch (_) {
        _message('Cloud save failed. Task saved locally.');
      }
    }
    setState(() => _tasks.add({'title': value, 'done': false}));
    await _saveTasks();
  }

  Future<void> _removeTask(int index) async {
    setState(() => _tasks.removeAt(index));
    await _saveTasks();
  }

  Future<void> _editCloudTask(String id, String current) async {
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit task'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty) return;
    try {
      await _cloudTasks!.doc(id).update({
        'title': updated,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      _message('Task update failed.');
    }
  }

  Widget _taskList() {
    final cloud = _cloudTasks;
    if (cloud == null) {
      return Column(
        children: _tasks
            .asMap()
            .entries
            .map(
              (entry) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: entry.value['done'] as bool? ?? false,
                title: Text(entry.value['title'].toString()),
                onChanged: (value) async {
                  setState(() => entry.value['done'] = value ?? false);
                  await _saveTasks();
                },
                secondary: IconButton(
                  onPressed: () => _removeTask(entry.key),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            )
            .toList(),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: cloud.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Cloud tasks unavailable.');
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Text('No tasks yet.');
        return Column(
          children: docs.map((doc) {
            final task = doc.data();
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: task['done'] == true,
              title: Text(task['title']?.toString() ?? ''),
              onChanged: (value) => doc.reference.update({
                'done': value == true,
                'updatedAt': FieldValue.serverTimestamp(),
              }),
              secondary: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () =>
                        _editCloudTask(doc.id, task['title']?.toString() ?? ''),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    onPressed: () => doc.reference.delete(),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _notify(String title, String body) async {
    if (kIsWeb) {
      _message('Open the Android app to test notifications.');
      return;
    }
    try {
      await _notificationsReady;
      if (!_notificationsInitialized) {
        _message(
          'Notifications are unavailable. Reopen the app and try again.',
        );
        return;
      }
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      if (granted == false) {
        _message(
          'Allow notifications for LPU Dashboard in your phone settings.',
        );
        return;
      }
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'lpu_reminders',
          'Campus Reminders',
          channelDescription: 'Study, assignment, and campus reminders',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      );
      await _notifications.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        details,
      );
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _notificationsSent++);
      await prefs.setInt('week6_notifications', _notificationsSent);
      _message('$title sent. Check the notification shade.');
    } catch (_) {
      _message('Notification could not be sent on this device.');
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _loadBiometrics() async {
    try {
      final types = await _auth.getAvailableBiometrics();
      if (mounted) setState(() => _biometrics = types);
    } catch (_) {
      // Not available on the web preview.
    }
  }

  bool get _faceAvailable => _biometrics.contains(BiometricType.face);
  bool get _fingerprintAvailable =>
      _biometrics.contains(BiometricType.fingerprint);

  String get _faceStatus => _faceAvailable
      ? 'Available'
      : _biometrics.isEmpty
      ? 'Not set up on this phone'
      : 'Not reported by this phone (uses ${_biometrics.length} other biometric type${_biometrics.length == 1 ? '' : 's'})';

  Future<void> _logLoginToCloud(String method) async {
    if (_uid.isEmpty || Firebase.apps.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('logins')
          .add({'at': FieldValue.serverTimestamp(), 'method': method});
    } catch (_) {}
  }

  Future<void> _authenticate({bool face = false}) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _authenticationAttempts++);
    await prefs.setInt('week6_auth_attempts', _authenticationAttempts);
    try {
      // Face uses biometric-only; fingerprint also accepts the phone's screen lock.
      final success = await _auth.authenticate(
        localizedReason: face
            ? 'Authenticate with Face to access the LPU dashboard'
            : 'Authenticate to access the LPU dashboard',
        biometricOnly: face,
      );
      if (success) {
        final now = DateTime.now();
        await prefs.setString('week6_last_login', now.toIso8601String());
        if (mounted) {
          setState(() {
            _lastLogin = now;
            _accessStatus = 'Access granted';
          });
        }
        await _logLoginToCloud(face ? 'face' : 'fingerprint');
      } else if (mounted) {
        setState(() => _accessStatus = 'Access denied');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _accessStatus = 'Access denied');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biometric authentication is unavailable.'),
          ),
        );
      }
    }
    await _syncStats();
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  String _time(DateTime? value) => value == null
      ? 'Never'
      : '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Connected Dashboard')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _section('User Profile', Icons.account_circle_outlined, [
          const Text('LPU Student'),
          Text('Device: $_device'),
          Text(
            'User ID: ${_uid.isEmpty ? 'Not connected' : _uid.substring(0, _uid.length < 8 ? _uid.length : 8)}',
          ),
          Text('Last login: ${_time(_lastLogin)}'),
        ]),
        _section('Current Location', Icons.location_on_outlined, [
          Text(_locationStatus),
          if (_position != null) ...[
            Text('Latitude: ${_position!.latitude.toStringAsFixed(6)}'),
            Text('Longitude: ${_position!.longitude.toStringAsFixed(6)}'),
            Text('Altitude: ${_position!.altitude.toStringAsFixed(1)} m'),
            Text('Accuracy: ${_position!.accuracy.toStringAsFixed(1)} m'),
            Text('Speed: ${_position!.speed.toStringAsFixed(1)} m/s'),
          ],
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: _locate,
                icon: const Icon(Icons.my_location),
                label: const Text('Locate'),
              ),
              TextButton.icon(
                onPressed: _openMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Open Map'),
              ),
            ],
          ),
        ]),
        _section('Emergency Contacts', Icons.contact_phone_outlined, [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _launch('tel:+63464814100'),
                child: const Text('Call Security'),
              ),
              OutlinedButton(
                onPressed: () => _launch('tel:+63464814100'),
                child: const Text('Call Adviser'),
              ),
              OutlinedButton(
                onPressed: () => _launch('mailto:info@lpu.edu.ph'),
                child: const Text('Email Support'),
              ),
              OutlinedButton(
                onPressed: () => _launch(
                  'sms:+63464814100?body=SOS%20from%20an%20LPU%20student',
                ),
                child: const Text('Send SOS SMS'),
              ),
            ],
          ),
        ]),
        _section('Tasks', Icons.task_alt_outlined, [
          Text(_syncStatus),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _taskController,
                  decoration: const InputDecoration(hintText: 'Add task'),
                ),
              ),
              IconButton(
                onPressed: _addTask,
                icon: const Icon(Icons.add_circle, color: lpuMaroon),
              ),
            ],
          ),
          _taskList(),
        ]),
        _section(
          'Notifications',
          Icons.notifications_outlined,
          [
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _notify(
                    'Study Reminder',
                    'It is time to review your lessons.',
                  ),
                  child: const Text('Study'),
                ),
                TextButton(
                  onPressed: () => _notify(
                    'Assignment Reminder',
                    'Check your pending assignments.',
                  ),
                  child: const Text('Assignment'),
                ),
                TextButton(
                  onPressed: () => _notify(
                    'Daily Check-In',
                    'Open your LPU dashboard for today.',
                  ),
                  child: const Text('Check-In'),
                ),
              ],
            ),
            Text('Notifications sent: $_notificationsSent'),
          ],
          onIconTap: () => _notify(
            'Campus Notification',
            'Your LPU campus reminder is ready.',
          ),
        ),
        _section('Security Center', Icons.fingerprint, [
          Text(
            'Fingerprint Login: ${_fingerprintAvailable
                ? 'Available'
                : _biometrics.isEmpty
                ? 'Not set up on this phone'
                : 'Not reported by this phone'}',
          ),
          Text('Face Authentication: $_faceStatus'),
          Text('Last login: ${_time(_lastLogin)}'),
          Text('Authentication attempts: $_authenticationAttempts'),
          Text('Access Status: $_accessStatus'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton.icon(
                onPressed: () => _authenticate(),
                icon: const Icon(Icons.fingerprint),
                label: const Text('Authenticate'),
              ),
              OutlinedButton.icon(
                onPressed: () => _authenticate(face: true),
                icon: const Icon(Icons.face_outlined),
                label: const Text('Face Authentication'),
              ),
            ],
          ),
        ]),
        _section('Last Sync Time', Icons.cloud_done_outlined, [
          Text(
            _lastSync == null
                ? 'Not synced yet'
                : 'Last synced: ${_time(_lastSync)}',
          ),
          Text(_syncStatus),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _syncStats,
              icon: const Icon(Icons.sync),
              label: const Text('Sync now'),
            ),
          ),
        ]),
        _section('Dashboard Analytics', Icons.insights_outlined, [
          Text("Today's location visits: $_visitsToday"),
          Text('Total tasks completed: $_tasksDone'),
          Text('Cloud sync status: $_syncStatus'),
          Text('Notifications sent: $_notificationsSent'),
          Text('Authentication attempts: $_authenticationAttempts'),
        ]),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => BiometricGate.relock.value++,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ),
      ],
    ),
  );

  Widget _section(
    String title,
    IconData icon,
    List<Widget> children, {
    VoidCallback? onIconTap,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onIconTap == null)
                Icon(icon, color: lpuMaroon)
              else
                IconButton(
                  tooltip: 'Send a test notification',
                  onPressed: onIconTap,
                  icon: Icon(icon, color: lpuMaroon),
                ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(),
          ...children,
        ],
      ),
    ),
  );
}
