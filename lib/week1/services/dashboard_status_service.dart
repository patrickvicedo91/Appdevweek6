import 'package:http/http.dart' as http;
import 'platform_status.dart';

class DashboardStatusService {
  Future<Map<String, String>> read() async {
    final result = await readPlatformStatus();
    try {
      final response = await http
          .get(Uri.parse('https://jsonplaceholder.typicode.com/users'))
          .timeout(const Duration(seconds: 8));
      result['API'] = response.statusCode == 200
          ? 'Reachable'
          : 'HTTP ${response.statusCode}';
    } catch (_) {
      result['API'] = 'Unreachable';
    }
    return result;
  }
}
