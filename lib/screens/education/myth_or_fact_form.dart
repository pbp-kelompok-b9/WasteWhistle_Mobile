import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/education/myth_or_fact.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';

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
    if (!await ensureLoggedIn(context) || !mounted) return;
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.item == null
            ? 'Tambah Mitos atau Fakta'
            : 'Edit Mitos atau Fakta',
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _statement,
            maxLength: 255,
            decoration: const InputDecoration(
              labelText: 'Pernyataan terkait sampah',
              border: OutlineInputBorder(),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<bool>(
            initialValue: _isMyth,
            decoration: const InputDecoration(
              labelText: 'Klasifikasi (mitos/fakta)',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: true, child: Text('Mitos')),
              DropdownMenuItem(value: false, child: Text('Fakta')),
            ],
            onChanged: (value) => setState(() => _isMyth = value ?? true),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _explanation,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Penjelasan',
              border: OutlineInputBorder(),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _sourceUrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Sumber pernyataan (opsional)',
              hintText: 'https://...',
              border: OutlineInputBorder(),
            ),
            validator: _validateUrl,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const CircularProgressIndicator()
                : Text(widget.item == null ? 'Tambah' : 'Simpan perubahan'),
          ),
        ],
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
