import 'package:flutter/material.dart';

import '../models/api_user.dart';
import '../services/api_service.dart';
import '../utils/app_constants.dart';

class OnlineDirectoryScreen extends StatefulWidget {
  const OnlineDirectoryScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<OnlineDirectoryScreen> createState() => _OnlineDirectoryScreenState();
}

class _OnlineDirectoryScreenState extends State<OnlineDirectoryScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<ApiUser>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _apiService.fetchUsers();
  }

  void _refresh() {
    final future = _apiService.fetchUsers();
    setState(() => _usersFuture = future);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Online User Directory'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<ApiUser>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, color: lpuMaroon, size: 48),
                  const SizedBox(height: 10),
                  const Text('Unable to retrieve online users.'),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final users = snapshot.data ?? const <ApiUser>[];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (_, index) {
                  final user = users[index];
                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFF5E9EB),
                        child: Icon(Icons.person_outline, color: lpuMaroon),
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.email),
                            Text(user.phone),
                            Text(
                              user.company,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
