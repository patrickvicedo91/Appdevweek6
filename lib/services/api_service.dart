import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/api_user.dart';

class ApiService {
  static final Uri _endpoint = Uri.parse(
    'https://jsonplaceholder.typicode.com/users',
  );

  Future<List<ApiUser>> fetchUsers() async {
    final response = await http
        .get(_endpoint)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('API status ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) throw const FormatException('Invalid API response');
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ApiUser.fromJson)
        .toList(growable: false);
  }
}
