import 'package:flutter/foundation.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

/// Holds the in-memory authentication token for the current session.
class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken}) : _token = initialToken;

  final ApiClient _apiClient;
  String? _token;

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    _token = await _apiClient.obtainToken(username, password);
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;

    try {
      await _apiClient.logout(token: current);
    } on Exception {
      // Server gagal mencabut token (token sudah tidak valid / 401, atau
      // server tidak bisa dihubungi). Abaikan: user tetap harus ter-logout
      // di sisi aplikasi.
    } finally {
      clearSession();
    }
  }

  /// Menghapus token secara lokal tanpa menghubungi server.
  ///
  /// Dipakai setelah server membalas 401: token sudah tidak berlaku di server,
  /// jadi tidak perlu (dan tidak bisa) dicabut lewat endpoint logout.
  void clearSession() {
    if (_token == null) return;
    _token = null;
    notifyListeners();
  }
}
