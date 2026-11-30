import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/screens/certification_form.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

class ItemCard extends StatelessWidget {
  final ItemHomepage item;

  const ItemCard(this.item, {super.key});

  // Aksi ketika kartu ditekan oleh pengguna.
  Future<void> _onTap(BuildContext context) async {
    // Navigator diambil sebelum `await` agar tetap aman dipakai setelahnya.
    final navigator = Navigator.of(context);

    switch (item.name) {
      case 'Lihat Experience':
        navigator.push(
          MaterialPageRoute(builder: (context) => const ExperienceListScreen()),
        );
      case 'Tambah Experience':
        // Wajib login sebelum membuka form tambah experience.
        if (!await ensureLoggedIn(context)) return;
        navigator.push(
          MaterialPageRoute(builder: (context) => const ExperienceFormPage()),
        );
      case 'Lihat Education':
        navigator.push(
          MaterialPageRoute(builder: (context) => const EducationListScreen()),
        );
      case 'Tambah Education':
        // Wajib login sebelum membuka form; setelah tersimpan, daftar
        // education ditampilkan agar entri baru langsung terlihat.
        if (!await ensureLoggedIn(context)) return;
        await pushEducationFormThenList(navigator);
      case 'Tambah Sertifikasi':
        navigator.push(
          MaterialPageRoute(
            builder: (context) => const CertificationFormPage(),
          ),
        );
      case 'Logout':
        await _logout(context);
      default:
        _showSnackBar(context, "Kamu telah menekan tombol ${item.name}!");
    }
  }

  Future<void> _logout(BuildContext context) async {
    final authState = context.read<AuthState>();
    if (!authState.isLoggedIn) {
      _showSnackBar(context, "Kamu belum login.");
      return;
    }
    await authState.logout();
    if (!context.mounted) return;
    _showSnackBar(context, "Kamu berhasil logout.");
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      // Menggunakan warna sekunder dari skema tema aplikasi.
      color: item.color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _onTap(context),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, color: Colors.white, size: 30.0),
                const Padding(padding: EdgeInsets.all(3)),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
