import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import '../helpers/helpers.dart';

/// Opens [form] from a host page and stores whatever the form pops with.
class _FormHost extends StatelessWidget {
  const _FormHost({required this.form, required this.onResult});

  final Widget form;
  final ValueChanged<Education?> onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            final result = await Navigator.push<Education>(
              context,
              MaterialPageRoute(builder: (context) => form),
            );
            onResult(result);
          },
          child: const Text('Open form'),
        ),
      ),
    );
  }
}

void main() {
  late List<http.Request> requests;

  setUp(() => requests = []);

  ApiClient apiClientReturning(http.Response response) {
    return ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((request) async {
        requests.add(request);
        return response;
      }),
    );
  }

  Future<void> fillForm(
    WidgetTester tester, {
    String school = 'Universitas Indonesia',
    String degree = 'S2 Ilmu Komputer',
    String startedYear = '2026',
    String endedYear = '',
    String description = 'Program magister',
  }) async {
    await tester.enterText(
      find.byKey(const Key('education-school-field')),
      school,
    );
    await tester.enterText(
      find.byKey(const Key('education-degree-field')),
      degree,
    );
    await tester.enterText(
      find.byKey(const Key('education-started-year-field')),
      startedYear,
    );
    await tester.enterText(
      find.byKey(const Key('education-ended-year-field')),
      endedYear,
    );
    await tester.enterText(
      find.byKey(const Key('education-description-field')),
      description,
    );
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  group('EducationFormPage', () {
    testWidgets('shows validation errors and sends nothing when invalid', (
      tester,
    ) async {
      final apiClient = apiClientReturning(jsonResponse({}, 201));
      await tester.pumpApp(
        const EducationFormPage(),
        apiClient: apiClient,
        token: 'owner-token',
      );

      await tapSave(tester);

      expect(find.text('Institusi tidak boleh kosong!'), findsOneWidget);
      expect(find.text('Gelar / Jenjang tidak boleh kosong!'), findsOneWidget);
      expect(find.text('Tahun mulai wajib diisi!'), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('rejects an end year before the start year', (tester) async {
      final apiClient = apiClientReturning(jsonResponse({}, 201));
      await tester.pumpApp(
        const EducationFormPage(),
        apiClient: apiClient,
        token: 'owner-token',
      );

      await fillForm(tester, startedYear: '2024', endedYear: '2020');
      await tapSave(tester);

      expect(
        find.text('Tahun selesai tidak boleh sebelum tahun mulai!'),
        findsOneWidget,
      );
      expect(requests, isEmpty);
    });

    testWidgets('POSTs with the stored token and returns the saved entry', (
      tester,
    ) async {
      final apiClient = apiClientReturning(
        jsonResponse(
          educationJson(
            id: 'new-id',
            degree: 'S2 Ilmu Komputer',
            startedYear: 2026,
            description: 'Program magister',
          ),
          201,
        ),
      );
      Education? result;
      await tester.pumpApp(
        _FormHost(
          form: const EducationFormPage(),
          onResult: (value) => result = value,
        ),
        apiClient: apiClient,
        token: 'owner-token',
      );
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();

      await fillForm(tester);
      await tapSave(tester);

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/educations/');
      expect(request.headers['Authorization'], 'Token owner-token');
      expect(jsonDecode(request.body), {
        'school': 'Universitas Indonesia',
        'degree': 'S2 Ilmu Komputer',
        'started_year': 2026,
        'ended_year': null,
        'description': 'Program magister',
      });
      expect(find.text('Education berhasil ditambahkan!'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationFormPage), findsNothing);
      expect(result?.id, 'new-id');
    });

    testWidgets('on 401 clears the session and asks to log in again', (
      tester,
    ) async {
      final apiClient = apiClientReturning(
        jsonResponse({'detail': 'Invalid token.'}, 401),
      );
      final authState = await tester.pumpApp(
        const EducationFormPage(),
        apiClient: apiClient,
        token: 'revoked-token',
      );

      await fillForm(tester);
      await tapSave(tester);

      expect(authState.isLoggedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Sesi kamu sudah berakhir. Silakan login kembali.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the DRF error message for other failures', (
      tester,
    ) async {
      final apiClient = apiClientReturning(
        jsonResponse({
          'detail': 'You do not have permission to perform this action.',
        }, 403),
      );
      final authState = await tester.pumpApp(
        const EducationFormPage(),
        apiClient: apiClient,
        token: 'member-token',
      );

      await fillForm(tester);
      await tapSave(tester);

      expect(
        find.text(
          'Menyimpan education gagal (403): '
          'You do not have permission to perform this action.',
        ),
        findsOneWidget,
      );
      expect(authState.isLoggedIn, isTrue);
      expect(find.byType(EducationFormPage), findsOneWidget);
    });

    testWidgets('submitting while logged out opens the login screen', (
      tester,
    ) async {
      final apiClient = apiClientReturning(jsonResponse({}, 201));
      await tester.pumpApp(const EducationFormPage(), apiClient: apiClient);

      await fillForm(tester);
      await tapSave(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('edit mode is prefilled and sends PATCH', (tester) async {
      final apiClient = apiClientReturning(
        jsonResponse(educationJson(endedYear: 2028), 200),
      );
      final existing = Education.fromJson(educationJson());
      await tester.pumpApp(
        EducationFormPage(initialEducation: existing),
        apiClient: apiClient,
        token: 'owner-token',
      );

      expect(find.text('Edit Education'), findsOneWidget);
      expect(find.text('Universitas Indonesia'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('education-ended-year-field')),
        '2028',
      );
      await tapSave(tester);

      final request = requests.single;
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/educations/edu-1/');
      expect(jsonDecode(request.body)['ended_year'], 2028);
      expect(find.text('Education berhasil diperbarui!'), findsOneWidget);
    });
  });
}
