import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Daftar Education dari `GET /api/v1/educations/` (publik, tanpa login).
class EducationListScreen extends StatefulWidget {
  const EducationListScreen({super.key});

  @override
  State<EducationListScreen> createState() => _EducationListScreenState();
}

class _EducationListScreenState extends State<EducationListScreen> {
  // Dibuat sekali di initState (bukan di build) agar request tidak terkirim
  // ulang setiap kali widget di-rebuild.
  late Future<List<Education>> _educationsFuture;

  @override
  void initState() {
    super.initState();
    _educationsFuture = context.read<ApiClient>().getEducations();
  }

  Future<void> _reload() async {
    final future = context.read<ApiClient>().getEducations();
    setState(() {
      _educationsFuture = future;
    });
    try {
      await future;
    } on Exception {
      // Error ditampilkan oleh FutureBuilder; jangan diteruskan ke
      // RefreshIndicator supaya tidak menjadi unhandled exception.
    }
  }

  Future<void> _addEducation() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final created = await Navigator.push<Education>(
      context,
      MaterialPageRoute(builder: (context) => const EducationFormPage()),
    );
    if (created != null && mounted) await _reload();
  }

  Future<void> _openDetail(Education education) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => EducationDetailScreen(education: education),
      ),
    );
    // Entri bisa saja diedit atau dihapus di halaman detail.
    if (mounted) await _reload();
  }

  String _errorMessage(Object? error) {
    if (error is ApiException) {
      return 'Gagal memuat education (${error.statusCode}): '
          '${error.userMessage}';
    }
    return 'Gagal memuat education: tidak dapat terhubung ke server.';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Education',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEducation,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Education>>(
        future: _educationsFuture,
        builder: (context, snapshot) {
          // Saat refresh, FutureBuilder tetap menyimpan data lama, jadi
          // spinner penuh hanya muncul ketika belum ada data sama sekali.
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off, size: 48, color: colorScheme.error),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage(snapshot.error),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final educations = snapshot.data ?? const <Education>[];

          if (educations.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                // Wajib agar bisa ditarik walaupun kontennya pendek.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(32),
                children: const [
                  SizedBox(height: 80),
                  Icon(Icons.school_outlined, size: 64),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada data education.',
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Tarik ke bawah untuk memuat ulang.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
              itemCount: educations.length,
              itemBuilder: (context, index) {
                final education = educations[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.school)),
                    title: Text(
                      education.degree,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${education.school}\n${education.period}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openDetail(education),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
