import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Menangani kegagalan pemanggilan API dengan cara yang seragam.
///
/// * `401 Unauthorized`: token sudah tidak berlaku, jadi sesi dihapus dan
///   user diminta login kembali.
/// * Status non-2xx lainnya: tampilkan pesan error dari DRF di SnackBar.
/// * Error jaringan: tampilkan pesan bahwa server tidak bisa dihubungi.
///
/// Mengembalikan `true` jika user berhasil login ulang setelah 401, sehingga
/// pemanggil boleh mengulang aksinya dengan token yang baru.
Future<bool> handleApiError(
  BuildContext context,
  Object error, {
  required String action,
}) async {
  if (error is ApiException && error.statusCode == 401) {
    context.read<AuthState>().clearSession();
    _showSnackBar(context, 'Sesi kamu sudah berakhir. Silakan login kembali.');
    return ensureLoggedIn(context);
  }

  final message = error is ApiException
      ? '$action gagal (${error.statusCode}): ${error.userMessage}'
      : '$action gagal: tidak dapat terhubung ke server.';
  _showSnackBar(context, message);
  return false;
}

void _showSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
