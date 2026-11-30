import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    // Use a phone-sized portrait screen instead of the default 800x600.
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Fake HTTP client so the test never touches the real network.
    final apiClient = ApiClient(
      client: MockClient((request) async => http.Response('[]', 200)),
    );

    await tester.pumpWidget(MyApp(apiClient: apiClient));
  }

  testWidgets('Home page renders', (WidgetTester tester) async {
    await pumpHome(tester);

    expect(find.text('MyPortfolio'), findsOneWidget);
    expect(find.text('Selamat datang di MyPortfolio Mobile!'), findsOneWidget);
    expect(find.text('Lihat Education'), findsOneWidget);
    expect(find.text('Tambah Education'), findsOneWidget);
  });

  testWidgets('"Lihat Education" opens the public education list', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Lihat Education'));
    await tester.pumpAndSettle();

    expect(find.byType(EducationListScreen), findsOneWidget);
    expect(find.text('Belum ada data education.'), findsOneWidget);
  });

  testWidgets('"Tambah Education" requires login first', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Tambah Education'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('drawer links to the education list', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Education'));
    await tester.pumpAndSettle();

    expect(find.byType(EducationListScreen), findsOneWidget);
  });
}
