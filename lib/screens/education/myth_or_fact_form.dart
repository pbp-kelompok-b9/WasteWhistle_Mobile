import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/education/myth_or_fact.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';
import 'education_form_style.dart';

class MythOrFactFormPage extends StatefulWidget {
  const MythOrFactFormPage({super.key, this.item});
  final MythOrFact? item;
  @override
  State<MythOrFactFormPage> createState() => _MythOrFactFormPageState();
}

class _MythOrFactFormPageState extends State<MythOrFactFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _statement = TextEditingController(
    text: widget.item?.statement ?? '',
  );
  late final _explanation = TextEditingController(
    text: widget.item?.explanation ?? '',
  );
  late final _sourceUrl = TextEditingController(
    text: widget.item?.sourceUrl ?? '',
  );
  late bool _isMyth = widget.item?.isMyth ?? true;
  bool _saving = false;
  @override
  void dispose() {
    _statement.dispose();
    _explanation.dispose();
    _sourceUrl.dispose();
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
      await api.saveMythOrFact(
        MythOrFact(
          id: widget.item?.id,
          statement: _statement.text.trim(),
          isMyth: _isMyth,
          explanation: _explanation.text.trim(),
          sourceUrl: _sourceUrl.text.trim(),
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
                : 'Gagal menyimpan mitos/fakta (${error.statusCode}).',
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
        heroTitle: widget.item == null
            ? 'Tambah Mitos atau Fakta'
            : 'Edit Mitos atau Fakta',
        heroCaption: 'PANDUAN & EDUKASI SAMPAH',
        heroSubtitle: 'Tambahkan informasi untuk kartu mitos atau fakta',
        sectionIcon: Icons.quiz_outlined,
        sectionTitle: 'Informasi Mitos atau Fakta',
        sectionSubtitle: 'Lengkapi pernyataan, klasifikasi, dan sumbernya',
        fields: [
          TextFormField(
            controller: _statement,
            maxLength: 255,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Pernyataan terkait sampah',
              maxLength: 255,
              prefixIcon: const Icon(Icons.fact_check_outlined, size: 18),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<bool>(
            initialValue: _isMyth,
            decoration: educationFormDecoration(
              'Klasifikasi (mitos/fakta)',
              prefixIcon: const Icon(Icons.rule_outlined, size: 18),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Mitos')),
              DropdownMenuItem(value: false, child: Text('Fakta')),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _isMyth = value ?? true),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _explanation,
            maxLines: 4,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Penjelasan',
              prefixIcon: const Icon(Icons.notes_outlined, size: 18),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _sourceUrl,
            keyboardType: TextInputType.url,
            style: educationFormInputTextStyle(),
            decoration: educationFormDecoration(
              'Sumber pernyataan (opsional)',
              hint: 'https://...',
              prefixIcon: const Icon(Icons.link_outlined, size: 18),
            ),
            validator: _validateUrl,
          ),
        ],
        actions: educationFormSubmitButton(
          saving: _saving,
          onPressed: _saving ? null : _submit,
          onCancel: () => Navigator.pop(context),
          label: widget.item == null ? 'Tambah' : 'Simpan perubahan',
        ),
      ),
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;
String? _validateUrl(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  return uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty
      ? null
      : 'Masukkan URL http:// atau https:// yang valid.';
}
