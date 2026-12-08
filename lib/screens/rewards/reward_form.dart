import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/reward.dart';
import '../../services/auth_state.dart';
import '../../services/rewards_api.dart';
import '../../widgets/auth_guard.dart';
import '../../widgets/rewards/rewards_style.dart';

class RewardFormPage extends StatefulWidget {
  const RewardFormPage({super.key, required this.api, this.reward});

  final RewardsApi api;
  final Reward? reward;

  @override
  State<RewardFormPage> createState() => _RewardFormPageState();
}

class _RewardFormPageState extends State<RewardFormPage> {
  static const Map<String, String> _kategoriLabels = {
    'transportasi': 'Transportasi',
    'belanja': 'Belanja',
    'lingkungan': 'Lingkungan',
    'acara': 'Acara',
    'lainnya': 'Lainnya',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama = TextEditingController(
    text: widget.reward?.nama ?? '',
  );
  late final TextEditingController _deskripsi = TextEditingController(
    text: widget.reward?.deskripsi ?? '',
  );
  late final TextEditingController _hargaPoin = TextEditingController(
    text: widget.reward == null ? '' : '${widget.reward!.hargaPoin}',
  );
  late final TextEditingController _stok = TextEditingController(
    text: widget.reward == null ? '0' : '${widget.reward!.stok}',
  );
  late final TextEditingController _gambar = TextEditingController(
    text: widget.reward?.gambar ?? '',
  );
  late final TextEditingController _levelMinimal = TextEditingController(
    text: widget.reward == null ? '1' : '${widget.reward!.levelMinimal}',
  );
  late String _kategori =
      widget.reward != null &&
          _kategoriLabels.containsKey(widget.reward!.kategori)
      ? widget.reward!.kategori
      : 'lainnya';
  bool _saving = false;

  @override
  void dispose() {
    _nama.dispose();
    _deskripsi.dispose();
    _hargaPoin.dispose();
    _stok.dispose();
    _gambar.dispose();
    _levelMinimal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!await ensureStaff(context) || !mounted) {
      return;
    }
    final token = context.read<AuthState>().token;
    if (token == null) {
      return;
    }

    setState(() => _saving = true);
    final draft = RewardDraft(
      nama: _nama.text.trim(),
      deskripsi: _deskripsi.text.trim(),
      kategori: _kategori,
      hargaPoin: int.parse(_hargaPoin.text.trim()),
      stok: int.parse(_stok.text.trim()),
      gambar: _gambar.text.trim(),
      levelMinimal: int.parse(_levelMinimal.text.trim()),
    );

    try {
      if (widget.reward == null) {
        await widget.api.createReward(draft, token: token);
      } else {
        await widget.api.updateReward(widget.reward!.id, draft, token: token);
      }
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Tidak dapat terhubung ke server. Silakan coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RewardsColors.background,
      appBar: AppBar(
        title: Text(
          widget.reward == null ? 'Tambah Hadiah' : 'Edit Hadiah',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: RewardsColors.ink,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _field(
                controller: _nama,
                label: 'Nama hadiah',
                hint: 'Contoh: Voucher Belanja',
                maxLength: 255,
                validator: _required,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _deskripsi,
                label: 'Deskripsi',
                hint: 'Jelaskan hadiah atau voucher ini.',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _kategori,
                decoration: _decoration('Kategori'),
                items: _kategoriLabels.entries
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.key,
                        child: Text(item.value, style: TextStyle(fontSize: 13)),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _kategori = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      controller: _hargaPoin,
                      label: 'Harga poin',
                      hint: '100',
                      keyboardType: TextInputType.number,
                      validator: _positiveInt,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      controller: _stok,
                      label: 'Stok',
                      hint: '0',
                      keyboardType: TextInputType.number,
                      validator: _nonNegativeInt,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(
                controller: _levelMinimal,
                label: 'Level minimal',
                hint: '1',
                keyboardType: TextInputType.number,
                validator: _minimumOne,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _gambar,
                label: 'URL gambar',
                hint: 'https://contoh.com/gambar.jpg',
                keyboardType: TextInputType.url,
                validator: _imageUrl,
              ),
              const SizedBox(height: 6),
              const Text(
                'Kosongkan URL gambar jika hadiah tidak memiliki foto.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: RewardsColors.muted,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: RewardsColors.green700,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.reward == null
                              ? 'Tambah Hadiah'
                              : 'Simpan Perubahan',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textInputAction: maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      validator: validator,
      style: const TextStyle(fontSize: 13, color: RewardsColors.ink),
      decoration: _decoration(label, hint: hint, maxLength: maxLength),
    );
  }

  InputDecoration _decoration(String label, {String? hint, int? maxLength}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: RewardsColors.border),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: maxLength != null ? null : '',
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(fontSize: 13, color: RewardsColors.muted),
      hintStyle: const TextStyle(fontSize: 13, color: RewardsColors.muted),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: RewardsColors.green700, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    );
  }
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;

String? _positiveInt(String? value) {
  final parsed = int.tryParse(value?.trim() ?? '');
  if (parsed == null) {
    return 'Masukkan angka.';
  }
  if (parsed <= 0) {
    return 'Harus lebih dari 0.';
  }
  return null;
}

String? _nonNegativeInt(String? value) {
  final parsed = int.tryParse(value?.trim() ?? '');
  if (parsed == null) {
    return 'Masukkan angka.';
  }
  if (parsed < 0) {
    return 'Tidak boleh negatif.';
  }
  return null;
}

String? _minimumOne(String? value) {
  final parsed = int.tryParse(value?.trim() ?? '');
  if (parsed == null) {
    return 'Masukkan angka.';
  }
  if (parsed < 1) {
    return 'Minimal 1.';
  }
  return null;
}

String? _imageUrl(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null ||
      !uri.hasScheme ||
      !uri.hasAuthority ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return 'Gunakan URL http:// atau https:// yang valid.';
  }
  return null;
}
