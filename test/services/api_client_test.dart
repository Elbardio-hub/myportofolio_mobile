import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import '../helpers/helpers.dart';

const _baseUrl = 'http://api.test';

void main() {
  late List<http.Request> requests;

  /// Builds an [ApiClient] whose HTTP calls are answered by [handler].
  ApiClient clientReturning(http.Response Function(http.Request) handler) {
    return ApiClient(
      baseUrl: _baseUrl,
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  setUp(() => requests = []);

  const newEducation = Education(
    school: 'Universitas Indonesia',
    degree: 'S2 Ilmu Komputer',
    startedYear: 2026,
  );

  group('getEducations', () {
    test('sends a public GET without a token and parses the list', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse([
          educationJson(),
          educationJson(id: 'edu-2', school: 'SMA Negeri 1', endedYear: 2024),
        ], 200),
      );

      final educations = await apiClient.getEducations();

      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.toString(), '$_baseUrl/api/v1/educations/');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(educations.map((e) => e.school), [
        'Universitas Indonesia',
        'SMA Negeri 1',
      ]);
      expect(educations.last.endedYear, 2024);
    });

    test('throws ApiException on a non-2xx response', () async {
      final apiClient = clientReturning(
        (_) => http.Response('Server Error', 500),
      );

      await expectLater(
        apiClient.getEducations(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });
  });

  group('createEducation', () {
    test('POSTs writable fields with the token header', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse(
          educationJson(id: 'new-id', degree: 'S2 Ilmu Komputer'),
          201,
        ),
      );

      final created = await apiClient.createEducation(
        newEducation,
        token: 'abc123',
      );

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.toString(), '$_baseUrl/api/v1/educations/');
      expect(request.headers['Authorization'], 'Token abc123');
      expect(request.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(request.body), {
        'school': 'Universitas Indonesia',
        'degree': 'S2 Ilmu Komputer',
        'started_year': 2026,
        'ended_year': null,
        'description': '',
      });
      expect(created.id, 'new-id');
    });

    test('throws ApiException with 401 when the token is rejected', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse({'detail': 'Invalid token.'}, 401),
      );

      await expectLater(
        apiClient.createEducation(newEducation, token: 'revoked'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.userMessage, 'userMessage', 'Invalid token.'),
        ),
      );
    });
  });

  group('updateEducation', () {
    test('PATCHes the detail URL with the token header', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse(educationJson(endedYear: 2028), 200),
      );

      final updated = await apiClient.updateEducation(
        'edu-1',
        newEducation,
        token: 'abc123',
      );

      final request = requests.single;
      expect(request.method, 'PATCH');
      expect(request.url.toString(), '$_baseUrl/api/v1/educations/edu-1/');
      expect(request.headers['Authorization'], 'Token abc123');
      expect(updated.endedYear, 2028);
      expect(updated.isOngoing, isFalse);
    });
  });

  group('deleteEducation', () {
    test('DELETEs the detail URL and accepts 204 No Content', () async {
      final apiClient = clientReturning((_) => http.Response('', 204));

      await apiClient.deleteEducation('edu-1', token: 'abc123');

      final request = requests.single;
      expect(request.method, 'DELETE');
      expect(request.url.toString(), '$_baseUrl/api/v1/educations/edu-1/');
      expect(request.headers['Authorization'], 'Token abc123');
    });

    test('throws ApiException with 403 for users without permission', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse({
          'detail': 'You do not have permission to perform this action.',
        }, 403),
      );

      await expectLater(
        apiClient.deleteEducation('edu-1', token: 'member-token'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
    });
  });

  group('obtainToken', () {
    test('POSTs credentials and returns the token', () async {
      final apiClient = clientReturning(
        (_) => jsonResponse({'token': 'fresh-token'}, 200),
      );

      final token = await apiClient.obtainToken('owner', 'secret');

      final request = requests.single;
      expect(request.url.toString(), '$_baseUrl/api/v1/auth/token/');
      expect(jsonDecode(request.body), {
        'username': 'owner',
        'password': 'secret',
      });
      expect(token, 'fresh-token');
    });
  });

  group('ApiException.userMessage', () {
    test('uses the DRF "detail" field when present', () {
      const error = ApiException(401, '{"detail": "Invalid token."}');
      expect(error.userMessage, 'Invalid token.');
    });

    test('joins DRF field errors', () {
      const error = ApiException(
        400,
        '{"school": ["This field may not be blank."], '
        '"started_year": ["A valid integer is required."]}',
      );
      expect(
        error.userMessage,
        'school: This field may not be blank.\n'
        'started_year: A valid integer is required.',
      );
    });

    test('falls back to the status code for non-JSON bodies', () {
      const error = ApiException(500, '<html>Server Error</html>');
      expect(error.userMessage, 'Request failed with status 500.');
    });
  });
}
