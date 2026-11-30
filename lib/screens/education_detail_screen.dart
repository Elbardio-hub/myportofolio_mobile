import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/api_error_handler.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Menampilkan seluruh field sebuah [Education], dengan aksi Edit (PATCH)
/// dan Hapus (DELETE) yang memerlukan login.
class EducationDetailScreen extends StatefulWidget {
  const EducationDetailScreen({required this.education, super.key});

  final Education education;

  @override
  State<EducationDetailScreen> createState() => _EducationDetailScreenState();
}

class _EducationDetailScreenState extends State<EducationDetailScreen> {
  late Education _education = widget.education;
  bool _isDeleting = false;

  Future<void> _edit() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final updated = await Navigator.push<Education>(
      context,
      MaterialPageRoute(
        builder: (context) => EducationFormPage(initialEducation: _education),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _education = updated);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus education?'),
          content: Text(
            '"${_education.degree} - ${_education.school}" akan dihapus '
            'secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) await _delete();
  }

  Future<void> _delete() async {
    final id = _education.id;
    if (id == null) return;
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final token = context.read<AuthState>().token;
    if (token == null) return;
    final apiClient = context.read<ApiClient>();

    setState(() => _isDeleting = true);
    try {
      await apiClient.deleteEducation(id, token: token);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Education berhasil dihapus.')),
        );
      Navigator.pop(context);
    } on Exception catch (error) {
      if (!mounted) return;
      final loggedInAgain = await handleApiError(
        context,
        error,
        action: 'Menghapus education',
      );
      if (loggedInAgain && mounted) await _delete();
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final education = _education;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Education'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: _isDeleting ? null : _edit,
            icon: const Icon(Icons.edit),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: _isDeleting ? null : _confirmDelete,
            icon: _isDeleting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(education.degree, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(education.school, style: textTheme.titleMedium),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: Icon(
                education.isOngoing ? Icons.timelapse : Icons.check_circle,
                size: 18,
              ),
              label: Text(education.isOngoing ? 'Sedang ditempuh' : 'Selesai'),
            ),
          ),
          const Divider(height: 32),
          _DetailItem(
            icon: Icons.account_balance,
            label: 'Institusi',
            value: education.school,
          ),
          _DetailItem(
            icon: Icons.workspace_premium,
            label: 'Gelar / Jenjang',
            value: education.degree,
          ),
          _DetailItem(
            icon: Icons.event,
            label: 'Tahun Mulai',
            value: '${education.startedYear}',
          ),
          _DetailItem(
            icon: Icons.event_available,
            label: 'Tahun Selesai',
            value: education.endedYear?.toString() ?? 'Masih berlangsung',
          ),
          _DetailItem(
            icon: Icons.notes,
            label: 'Deskripsi',
            value: education.description.isEmpty ? '-' : education.description,
          ),
          _DetailItem(
            icon: Icons.star,
            label: 'Jumlah Bintang',
            value: '${education.starCount}',
          ),
          _DetailItem(
            icon: Icons.people,
            label: 'Diberi bintang oleh',
            value: education.starredByNames.isEmpty
                ? '-'
                : education.starredByNames,
          ),
          _DetailItem(icon: Icons.tag, label: 'ID', value: education.id ?? '-'),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: SelectableText(value),
    );
  }
}
