import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/education/waste_guide.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';
import 'education_form_style.dart';

class WasteGuideFormPage extends StatefulWidget {
  const WasteGuideFormPage({super.key, this.guide});
  final WasteGuide? guide;

  @override
  State<WasteGuideFormPage> createState() => _WasteGuideFormPageState();
}

class _WasteGuideFormPageState extends State<WasteGuideFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.guide?.name ?? '');
  late final _description = TextEditingController(
    text: widget.guide?.description ?? '',
  );
  late final _instruction = TextEditingController(
    text: widget.guide?.handlingInstruction ?? '',
  );
  late String _category =
      WasteGuide.categories.containsKey(widget.guide?.category)
      ? widget.guide!.category
      : 'organik';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _instruction.dispose();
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
      await api.saveWasteGuide(
        WasteGuide(
          id: widget.guide?.id,
          name: _name.text.trim(),
          category: _category,
          description: _description.text.trim(),
          handlingInstruction: _instruction.text.trim(),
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
                : 'Gagal menyimpan panduan (${error.statusCode}).',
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
        heroTitle: widget.guide == null
            ? 'Tambah Panduan Sampah'
            : 'Edit Panduan Sampah',
        heroCaption: 'PANDUAN & EDUKASI SAMPAH',
        heroSubtitle: 'Lengkapi panduan pemilahan dan penanganan sampah',
        sectionIcon: Icons.recycling_outlined,
        sectionTitle: 'Informasi Panduan Sampah',
        sectionSubtitle: 'Isi identitas, kategori, dan langkah penanganannya',
        fields: [
          TextFormField(
            controller: _name,
            maxLength: 100,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Nama sampah',
              maxLength: 100,
              prefixIcon: const Icon(Icons.delete_outline, size: 18),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: educationFormDecoration(
              'Kategori sampah',
              prefixIcon: const Icon(Icons.category_outlined, size: 18),
            ),
            items: WasteGuide.categories.entries
                .map(
                  (item) => DropdownMenuItem(
                    value: item.key,
                    child: Text(item.value),
                  ),
                )
                .toList(),
            onChanged: _saving
                ? null
                : (value) => setState(() => _category = value ?? 'organik'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLines: 3,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Deskripsi sampah',
              prefixIcon: const Icon(Icons.info_outline, size: 18),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _instruction,
            maxLines: 3,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Instruksi penanganan sampah',
              prefixIcon: const Icon(Icons.handyman_outlined, size: 18),
            ),
            validator: _required,
          ),
        ],
        actions: educationFormSubmitButton(
          saving: _saving,
          onPressed: _saving ? null : _submit,
          onCancel: () => Navigator.pop(context),
          label: widget.guide == null ? 'Tambah' : 'Simpan perubahan',
        ),
      ),
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;
