import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

/// A DRF-style education payload, as returned by `EducationSerializer`.
Map<String, dynamic> educationJson({
  String id = 'edu-1',
  String school = 'Universitas Indonesia',
  String degree = 'S1 Ilmu Komputer',
  int startedYear = 2024,
  int? endedYear,
  String description = 'Fakultas Ilmu Komputer',
  int starCount = 2,
  String starredByNames = 'alice, bob',
}) {
  return {
    'id': id,
    'school': school,
    'degree': degree,
    'started_year': startedYear,
    'ended_year': endedYear,
    'description': description,
    'is_ongoing': endedYear == null,
    'is_starred': false,
    'star_count': starCount,
    'starred_by_names': starredByNames,
  };
}

/// JSON response with the same content type DRF sends.
http.Response jsonResponse(Object? body, int statusCode) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const {'content-type': 'application/json'},
  );
}

extension PumpApp on WidgetTester {
  /// Pumps [home] with the same providers as `MyApp` on a phone-sized screen
  /// and returns the [AuthState] so tests can inspect the session.
  Future<AuthState> pumpApp(
    Widget home, {
    required ApiClient apiClient,
    String? token,
  }) async {
    view.physicalSize = const Size(430, 932);
    view.devicePixelRatio = 1.0;
    addTearDown(view.reset);

    final authState = AuthState(apiClient, initialToken: token);
    await pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: apiClient),
          ChangeNotifierProvider<AuthState>.value(value: authState),
        ],
        child: MaterialApp(home: home),
      ),
    );
    return authState;
  }
}
