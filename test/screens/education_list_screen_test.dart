import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import '../helpers/helpers.dart';

void main() {
  ApiClient apiClientWith(MockClientHandler handler) {
    return ApiClient(baseUrl: 'http://api.test', client: MockClient(handler));
  }

  group('EducationListScreen', () {
    testWidgets('shows a spinner, then the educations from the API', (
      tester,
    ) async {
      final apiClient = apiClientWith(
        (_) async => jsonResponse([
          educationJson(),
          educationJson(
            id: 'edu-2',
            school: 'SMA Negeri 1',
            degree: 'SMA',
            startedYear: 2021,
            endedYear: 2024,
          ),
        ], 200),
      );

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('S1 Ilmu Komputer'), findsOneWidget);
      expect(
        find.text('Universitas Indonesia\n2024 - Sekarang'),
        findsOneWidget,
      );
      expect(find.text('SMA'), findsOneWidget);
      expect(find.text('SMA Negeri 1\n2021 - 2024'), findsOneWidget);
    });

    testWidgets('shows the empty state when there is no data', (tester) async {
      final apiClient = apiClientWith((_) async => jsonResponse([], 200));

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data education.'), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);
    });

    testWidgets('shows the error with Retry, which reloads the list', (
      tester,
    ) async {
      var calls = 0;
      final apiClient = apiClientWith((_) async {
        calls++;
        return calls == 1
            ? http.Response('Server Error', 500)
            : jsonResponse([educationJson()], 200);
      });

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal memuat education (500)'), findsOne);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('S1 Ilmu Komputer'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('explains network failures', (tester) async {
      final apiClient = apiClientWith(
        (_) async => throw http.ClientException('Connection refused'),
      );

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();

      expect(find.textContaining('tidak dapat terhubung ke server'), findsOne);
    });

    testWidgets('pull to refresh fetches the list again', (tester) async {
      var calls = 0;
      final apiClient = apiClientWith((_) async {
        calls++;
        return jsonResponse([
          educationJson(degree: calls == 1 ? 'S1 Lama' : 'S1 Baru'),
        ], 200);
      });

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();
      expect(find.text('S1 Lama'), findsOneWidget);

      await tester.fling(find.text('S1 Lama'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('S1 Baru'), findsOneWidget);
    });

    testWidgets('tapping an entry opens the detail with every field', (
      tester,
    ) async {
      final apiClient = apiClientWith(
        (_) async => jsonResponse([educationJson()], 200),
      );

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();
      await tester.tap(find.text('S1 Ilmu Komputer'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationDetailScreen), findsOneWidget);
      for (final label in [
        'Institusi',
        'Gelar / Jenjang',
        'Tahun Mulai',
        'Tahun Selesai',
        'Deskripsi',
        'Jumlah Bintang',
        'Diberi bintang oleh',
        'ID',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Sedang ditempuh'), findsOneWidget);
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('Masih berlangsung'), findsOneWidget);
      expect(find.text('Fakultas Ilmu Komputer'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('alice, bob'), findsOneWidget);
      expect(find.text('edu-1'), findsOneWidget);
    });

    testWidgets('adding while logged out asks the user to log in first', (
      tester,
    ) async {
      final apiClient = apiClientWith((_) async => jsonResponse([], 200));

      await tester.pumpApp(const EducationListScreen(), apiClient: apiClient);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('EducationDetailScreen delete', () {
    testWidgets('sends an authenticated DELETE and refreshes the list', (
      tester,
    ) async {
      final requests = <http.Request>[];
      var deleted = false;
      final apiClient = apiClientWith((request) async {
        requests.add(request);
        if (request.method == 'DELETE') {
          deleted = true;
          return http.Response('', 204);
        }
        return jsonResponse(deleted ? [] : [educationJson()], 200);
      });

      await tester.pumpApp(
        const EducationListScreen(),
        apiClient: apiClient,
        token: 'owner-token',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('S1 Ilmu Komputer'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus education?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
      await tester.pumpAndSettle();

      final deleteRequest = requests.singleWhere((r) => r.method == 'DELETE');
      expect(deleteRequest.url.path, '/api/v1/educations/edu-1/');
      expect(deleteRequest.headers['Authorization'], 'Token owner-token');
      expect(find.byType(EducationDetailScreen), findsNothing);
      expect(find.text('Education berhasil dihapus.'), findsOneWidget);
      expect(find.text('Belum ada data education.'), findsOneWidget);
    });
  });
}
