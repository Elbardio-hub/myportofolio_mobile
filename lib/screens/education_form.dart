import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/api_error_handler.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Membuka [EducationFormPage] lalu, jika entri baru tersimpan, menampilkan
/// [EducationListScreen] agar entri tersebut langsung terlihat.
///
/// Pemanggil wajib menjalankan [ensureLoggedIn] terlebih dahulu.
Future<void> pushEducationFormThenList(NavigatorState navigator) async {
  final created = await navigator.push<Education>(
    MaterialPageRoute(builder: (context) => const EducationFormPage()),
  );
  if (created == null) return;
  await navigator.push<void>(
    MaterialPageRoute(builder: (context) => const EducationListScreen()),
  );
}

/// Formulir tambah/edit Education.
///
/// Tanpa [initialEducation] formulir mengirim `POST /api/v1/educations/`;
/// dengan [initialEducation] formulir mengirim `PATCH` ke entri tersebut.
/// Saat berhasil, halaman ditutup dengan mengembalikan [Education] yang
/// disimpan server sehingga pemanggil bisa menyegarkan tampilannya.
class EducationFormPage extends StatefulWidget {
  const EducationFormPage({this.initialEducation, super.key});

  final Education? initialEducation;

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

class _EducationFormPageState extends State<EducationFormPage> {
  static const _minYear = 1950;
  static final _maxYear = DateTime.now().year + 10;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _schoolController;
  late final TextEditingController _degreeController;
  late final TextEditingController _startedYearController;
  late final TextEditingController _endedYearController;
  late final TextEditingController _descriptionController;

  bool _isSubmitting = false;

  bool get _isEditing => widget.initialEducation != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEducation;
    _schoolController = TextEditingController(text: initial?.school);
    _degreeController = TextEditingController(text: initial?.degree);
    _startedYearController = TextEditingController(
      text: initial?.startedYear.toString(),
    );
    _endedYearController = TextEditingController(
      text: initial?.endedYear?.toString(),
    );
    _descriptionController = TextEditingController(text: initial?.description);
  }

  @override
  void dispose() {
    _schoolController.dispose();
    _degreeController.dispose();
    _startedYearController.dispose();
    _endedYearController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateRequiredText(
    String? value, {
    required String label,
    required int maxLength,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label tidak boleh kosong!';
    if (text.length > maxLength) return '$label maksimal $maxLength karakter!';
    return null;
  }

  String? _validateStartedYear(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Tahun mulai wajib diisi!';
    final year = int.tryParse(text);
    if (year == null || year < _minYear || year > _maxYear) {
      return 'Tahun mulai harus antara $_minYear dan $_maxYear!';
    }
    return null;
  }

  String? _validateEndedYear(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null; // kosong = masih berlangsung
    final year = int.tryParse(text);
    if (year == null || year < _minYear || year > _maxYear) {
      return 'Tahun selesai harus antara $_minYear dan $_maxYear!';
    }
    final startedYear = int.tryParse(_startedYearController.text.trim());
    if (startedYear != null && year < startedYear) {
      return 'Tahun selesai tidak boleh sebelum tahun mulai!';
    }
    return null;
  }

  Education _educationFromInput() {
    return Education(
      school: _schoolController.text.trim(),
      degree: _degreeController.text.trim(),
      startedYear: int.parse(_startedYearController.text.trim()),
      endedYear: int.tryParse(_endedYearController.text.trim()),
      description: _descriptionController.text.trim(),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Pengiriman tetap dijaga walaupun halaman ini hanya bisa dibuka setelah
    // login: sesi bisa saja dihapus (misalnya 401) saat formulir terbuka.
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final token = context.read<AuthState>().token;
    if (token == null) return;
    final apiClient = context.read<ApiClient>();
    final education = _educationFromInput();
    final editingId = widget.initialEducation?.id;

    setState(() => _isSubmitting = true);
    final Education saved;
    try {
      saved = editingId == null
          ? await apiClient.createEducation(education, token: token)
          : await apiClient.updateEducation(editingId, education, token: token);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final action = _isEditing
          ? 'Memperbarui education'
          : 'Menyimpan education';
      final loggedInAgain = await handleApiError(
        context,
        error,
        action: action,
      );
      // Setelah login ulang, kirim ulang data yang sudah diisi.
      if (loggedInAgain && mounted) await _submit();
      return;
    }

    if (!mounted) return;
    // Matikan loading sebelum dialog muncul agar spinner tidak terus berputar
    // di belakang dialog.
    setState(() => _isSubmitting = false);
    await _showSuccessDialog(saved);
    if (!mounted) return;
    Navigator.pop(context, saved);
  }

  Future<void> _showSuccessDialog(Education saved) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            _isEditing
                ? 'Education berhasil diperbarui!'
                : 'Education berhasil ditambahkan!',
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Institusi: ${saved.school}'),
                Text('Gelar/Jenjang: ${saved.degree}'),
                Text('Periode: ${saved.period}'),
                if (saved.description.isNotEmpty)
                  Text('Deskripsi: ${saved.description}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _decoration(String label, String hint, {String? helper}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Education' : 'Add Education Form',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  key: const Key('education-school-field'),
                  controller: _schoolController,
                  decoration: _decoration(
                    'Institusi',
                    'Contoh: Universitas Indonesia',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) => _validateRequiredText(
                    value,
                    label: 'Institusi',
                    maxLength: 225, // sama dengan max_length di model Django
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  key: const Key('education-degree-field'),
                  controller: _degreeController,
                  decoration: _decoration(
                    'Gelar / Jenjang',
                    'Contoh: S1 Ilmu Komputer',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) => _validateRequiredText(
                    value,
                    label: 'Gelar / Jenjang',
                    maxLength: 255,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  key: const Key('education-started-year-field'),
                  controller: _startedYearController,
                  decoration: _decoration('Tahun Mulai', 'Contoh: 2024'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  textInputAction: TextInputAction.next,
                  validator: _validateStartedYear,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  key: const Key('education-ended-year-field'),
                  controller: _endedYearController,
                  decoration: _decoration(
                    'Tahun Selesai (Opsional)',
                    'Contoh: 2028',
                    helper: 'Kosongkan jika masih berlangsung.',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  textInputAction: TextInputAction.next,
                  validator: _validateEndedYear,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  key: const Key('education-description-field'),
                  controller: _descriptionController,
                  decoration: _decoration(
                    'Deskripsi (Opsional)',
                    'Contoh: Fokus pada rekayasa perangkat lunak',
                  ),
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
