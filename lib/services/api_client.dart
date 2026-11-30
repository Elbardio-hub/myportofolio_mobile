import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/models/experience.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;

  /// Raw response body returned by the server.
  final String message;

  /// Human-readable message extracted from a DRF error body.
  ///
  /// DRF returns either `{"detail": "..."}` or field errors such as
  /// `{"school": ["This field may not be blank."]}`.
  String get userMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic> && decoded.isNotEmpty) {
        final detail = decoded['detail'];
        if (detail is String) return detail;
        return decoded.entries
            .map((entry) {
              final value = entry.value;
              final text = value is List ? value.join(' ') : '$value';
              return '${entry.key}: $text';
            })
            .join('\n');
      }
    } on FormatException {
      // Body is not JSON (for example an HTML 500 page); use the fallback.
    }
    return 'Request failed with status $statusCode.';
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the MyPortfolio Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const _educationsPath = '/api/v1/educations/';

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _headers({String? token, bool hasBody = false}) => {
    'Accept': 'application/json',
    if (hasBody) 'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Token $token',
  };

  Future<List<Experience>> getExperiences() async {
    final response = await _client.get(
      _uri('/api/v1/experiences/'),
      headers: _headers(),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Experience.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/experiences/'),
      headers: _headers(token: token, hasBody: true),
      body: jsonEncode(experience.toJson()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Experience.fromJson(decoded);
  }

  /// Public read: `GET /api/v1/educations/` (no token required).
  Future<List<Education>> getEducations() async {
    final response = await _client.get(
      _uri(_educationsPath),
      headers: _headers(),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Education.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Authenticated write: `POST /api/v1/educations/`.
  Future<Education> createEducation(
    Education education, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri(_educationsPath),
      headers: _headers(token: token, hasBody: true),
      body: jsonEncode(education.toJson()),
    );
    _ensureSuccess(response);

    return Education.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Authenticated partial update: `PATCH /api/v1/educations/<id>/`.
  Future<Education> updateEducation(
    String id,
    Education education, {
    required String token,
  }) async {
    final response = await _client.patch(
      _uri('$_educationsPath$id/'),
      headers: _headers(token: token, hasBody: true),
      body: jsonEncode(education.toJson()),
    );
    _ensureSuccess(response);

    return Education.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Authenticated delete: `DELETE /api/v1/educations/<id>/` (204 No Content).
  Future<void> deleteEducation(String id, {required String token}) async {
    final response = await _client.delete(
      _uri('$_educationsPath$id/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: _headers(hasBody: true),
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
