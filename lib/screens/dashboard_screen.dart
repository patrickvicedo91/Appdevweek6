import 'dart:async';

import 'package:flutter/material.dart';

import '../models/api_user.dart';
import '../models/student.dart';
import '../services/api_service.dart';
import '../services/student_repository.dart';
import '../utils/app_constants.dart';
import 'online_directory_screen.dart';
import 'student_records_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.apiService,
    this.studentRepository,
    this.enableAutoSync = true,
  });

  final ApiService? apiService;
  final StudentRepository? studentRepository;
  final bool enableAutoSync;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final ApiService _apiService;
  late final StudentRepository _studentRepository;
  List<Student> _students = [];
  List<ApiUser> _onlineUsers = [];
  Timer? _timer;
  DateTime? _lastUpdated;
  bool _loadingStudents = true;
  bool _syncing = false;
  String _syncStatus = 'Connecting';

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _studentRepository = widget.studentRepository ?? StudentRepository();
    _loadStudents();
    _syncUsers(showMessage: false);
    if (widget.enableAutoSync) {
      _timer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _syncUsers(showMessage: false),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    final students = await _studentRepository.loadStudents();
    if (mounted) {
      setState(() {
        _students = students;
        _loadingStudents = false;
      });
    }
  }

  Future<void> _syncUsers({bool showMessage = true}) async {
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _syncStatus = 'Syncing';
    });

    try {
      final users = await _apiService.fetchUsers();
      if (!mounted) return;
      setState(() {
        _onlineUsers = users;
        _lastUpdated = DateTime.now();
        _syncStatus = 'Online';
      });
      if (showMessage) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Sync successful.')));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _syncStatus = 'Offline');
      if (showMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync failed. Check your connection.')),
        );
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _refreshDashboard() async {
    await Future.wait([_loadStudents(), _syncUsers()]);
  }

  Future<void> _openStudentRecords() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentRecordsScreen()),
    );
    await _loadStudents();
  }

  double get _averageGrade {
    if (_students.isEmpty) return 0;
    final total = _students.fold<double>(0, (sum, item) => sum + item.grade);
    return total / _students.length;
  }

  Student? get _topStudent {
    if (_students.isEmpty) return null;
    return _students.reduce(
      (current, next) => next.grade > current.grade ? next : current,
    );
  }

  String _formatTime(DateTime? time) {
    if (time == null) return 'Not synced';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute:$second $period';
  }

  Color get _syncStatusColor => switch (_syncStatus) {
    'Online' => Colors.green.shade700,
    'Syncing' || 'Connecting' => Colors.blue.shade700,
    _ => Colors.red.shade700,
  };

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    String? detail,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: lpuMaroon, size: 25),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            if (detail != null) ...[
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Colors.black45),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _moduleButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFF5E9EB),
          child: Icon(icon, color: lpuMaroon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topStudent = _topStudent;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'LPU Student Management',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Dashboard',
            onPressed: _refreshDashboard,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _syncUsers(),
        icon: _syncing
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.sync),
        label: const Text('Sync'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900
              ? 5
              : constraints.maxWidth >= 600
              ? 3
              : 2;
          return RefreshIndicator(
            color: lpuMaroon,
            onRefresh: _refreshDashboard,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1050),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/lpu_logo_transparent.png',
                              width: 65,
                              height: 65,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Student Management Dashboard',
                                    style: TextStyle(
                                      color: lpuMaroon,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'LPU - CAVITE • Week 6',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        GridView.count(
                          crossAxisCount: columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent: 120,
                          children: [
                            _statCard(
                              icon: Icons.people_outline,
                              title: 'Total Students',
                              value: _loadingStudents
                                  ? '...'
                                  : '${_students.length}',
                            ),
                            _statCard(
                              icon: Icons.calculate_outlined,
                              title: 'Average Grade',
                              value: _averageGrade.toStringAsFixed(1),
                            ),
                            _statCard(
                              icon: Icons.emoji_events_outlined,
                              title: 'Top Performer',
                              value: topStudent?.name ?? 'None',
                              detail: topStudent == null
                                  ? null
                                  : 'Grade ${topStudent.grade.toStringAsFixed(1)}',
                            ),
                            _statCard(
                              icon: Icons.cloud_outlined,
                              title: 'Online Users',
                              value: '${_onlineUsers.length}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Modules',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _moduleButton(
                          icon: Icons.manage_accounts_outlined,
                          title: 'Student Records',
                          subtitle:
                              'Add, view, edit, delete, search, and filter',
                          onTap: _openStudentRecords,
                        ),
                        _moduleButton(
                          icon: Icons.public_outlined,
                          title: 'Online Directory',
                          subtitle: 'View users retrieved from the REST API',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OnlineDirectoryScreen(),
                            ),
                          ),
                        ),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          color: _syncStatusColor.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: _syncStatusColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  _syncStatus == 'Online'
                                      ? Icons.check_circle_outline
                                      : _syncStatus == 'Syncing' ||
                                            _syncStatus == 'Connecting'
                                      ? Icons.sync
                                      : Icons.cloud_off_outlined,
                                  color: _syncStatusColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '$_syncStatus • ${_onlineUsers.length} users retrieved • Last updated ${_formatTime(_lastUpdated)}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
