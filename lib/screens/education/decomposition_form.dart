import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/education/decomposition_info.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';
import 'education_form_style.dart';

class DecompositionFormPage extends StatefulWidget {
  const DecompositionFormPage({super.key, this.info});
  final DecompositionInfo? info;
  @override
  State<DecompositionFormPage> createState() => _DecompositionFormPageState();
}

class _DecompositionFormPageState extends State<DecompositionFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.info?.materialName ?? '',
  );
  late final _days = TextEditingController(
    text: widget.info?.estimatedDays.toString() ?? '',
  );
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    if (!await ensureStaff(context) || !mounted) return;
    final token = auth.token;
    if (token == null) return;
    setState(() => _saving = true);
    try {
      await api.saveDecompositionInfo(
        DecompositionInfo(
          id: widget.info?.id,
          materialName: _name.text.trim(),
          estimatedDays: int.parse(_days.text.trim()),
        ),
        token: token,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await auth.logout();
        if (!mounted) return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 403
                ? 'Akses khusus admin diperlukan.'
                : 'Gagal menyimpan data (${error.statusCode}).',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => educationFormScaffold(
    body: SafeArea(
      child: educationFormLayout(
        formKey: _formKey,
        heroTitle: widget.info == null
            ? 'Tambah Lama Penguraian'
            : 'Edit Lama Penguraian',
        heroCaption: 'PANDUAN & EDUKASI SAMPAH',
        heroSubtitle: 'Tambahkan estimasi waktu penguraian material sampah',
        sectionIcon: Icons.hourglass_bottom_rounded,
        sectionTitle: 'Informasi Penguraian',
        sectionSubtitle: 'Isi nama material dan perkiraan waktu penguraiannya',
        fields: [
          TextFormField(
            controller: _name,
            maxLength: 100,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Nama material',
              maxLength: 100,
              prefixIcon: const Icon(Icons.recycling_outlined, size: 18),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _days,
            keyboardType: TextInputType.number,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Perkiraan waktu penguraian (hari)',
              prefixIcon: const Icon(Icons.hourglass_bottom_rounded, size: 18),
            ),
            validator: (value) {
              final number = int.tryParse((value ?? '').trim());
              if (number == null || number < 0) {
                return 'Masukkan jumlah hari berupa angka 0 atau lebih.';
              }
              if (number > 2147483647) {
                return 'Nilai maksimal adalah 2.147.483.647 hari.';
              }
              return null;
            },
          ),
        ],
        actions: educationFormSubmitButton(
          saving: _saving,
          onPressed: _saving ? null : _submit,
          onCancel: () => Navigator.pop(context),
          label: widget.info == null ? 'Tambah' : 'Simpan perubahan',
        ),
      ),
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;
