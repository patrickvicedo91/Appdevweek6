import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lpu_student_management/models/api_user.dart';
import 'package:lpu_student_management/screens/dashboard_screen.dart';
import 'package:lpu_student_management/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApiService extends ApiService {
  @override
  Future<List<ApiUser>> fetchUsers() async {
    return const [
      ApiUser(
        name: 'API User',
        email: 'user@example.com',
        phone: '123456',
        company: 'Example Company',
      ),
    ];
  }
}

void main() {
  testWidgets('dashboard renders in portrait and landscape', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          apiService: FakeApiService(),
          enableAutoSync: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LPU Student Management'), findsOneWidget);
    expect(find.text('Student Records'), findsOneWidget);
    expect(find.text('Online Directory'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    expect(find.text('LPU Student Management'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
