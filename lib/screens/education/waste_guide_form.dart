import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/education/waste_guide.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.guide == null ? 'Tambah Panduan Sampah' : 'Edit Panduan Sampah',
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Nama sampah',
              border: OutlineInputBorder(),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Kategori sampah',
              border: OutlineInputBorder(),
            ),
            items: WasteGuide.categories.entries
                .map(
                  (item) => DropdownMenuItem(
                    value: item.key,
                    child: Text(item.value),
                  ),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _category = value ?? 'organik'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi sampah',
              border: OutlineInputBorder(),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _instruction,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Instruksi penanganan sampah',
              border: OutlineInputBorder(),
            ),
            validator: _required,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const CircularProgressIndicator()
                : Text(widget.guide == null ? 'Tambah' : 'Simpan perubahan'),
          ),
        ],
      ),
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;
