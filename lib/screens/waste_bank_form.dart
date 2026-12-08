import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/models/waste_bank.dart';
import 'package:wastewhistle_mobile/widgets/reporting/report_form.dart';
import 'package:wastewhistle_mobile/services/auth_state.dart';
import 'package:wastewhistle_mobile/services/directory_api_client.dart';
import 'package:wastewhistle_mobile/widgets/auth_guard.dart';

class WasteBankFormPage extends StatefulWidget {
  const WasteBankFormPage({super.key});

  @override
  State<WasteBankFormPage> createState() => _WasteBankFormPageState();
}

class _WasteBankFormPageState extends State<WasteBankFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  String _name = '';
  String _address = '';
  String _contactNumber = '';
  String _email = '';
  String _latitude = '';
  String _longitude = '';

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama bank sampah wajib diisi.';
    if (name.length > 100) return 'Nama maksimal 100 karakter.';
    return null;
  }

  String? _validateAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat wajib diisi.';
    }
    return null;
  }

  String? _validateContactNumber(String? value) {
    final contactNumber = value?.trim() ?? '';
    if (contactNumber.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(contactNumber)) {
      return 'Nomor kontak hanya boleh berisi angka.';
    }
    if (contactNumber.length > 15) {
      return 'Nomor kontak maksimal 15 karakter.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return null;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Masukkan alamat email yang valid.';
    }
    return null;
  }

  String? _validateCoordinate(
    String? value, {
    required String label,
    required double minimum,
    required double maximum,
  }) {
    final coordinate = double.tryParse(value?.trim() ?? '');
    if (coordinate == null || !coordinate.isFinite) {
      return 'Masukkan $label yang valid.';
    }
    if (coordinate < minimum || coordinate > maximum) {
      return '$label harus antara $minimum dan $maximum.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final latitude = double.tryParse(_latitude.trim());
    final longitude = double.tryParse(_longitude.trim());
    if (latitude == null || longitude == null) return;

    setState(() => _isSubmitting = true);
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;

      var token = context.read<AuthState>().token;
      if (token == null) {
        if (!await ensureLoggedIn(context) || !mounted) return;
        token = context.read<AuthState>().token;
        if (token == null) {
          _showMessage('Sesi login tidak tersedia.');
          return;
        }
      }

      final wasteBank = WasteBank(
        name: _name.trim(),
        address: _address.trim(),
        contactNumber: _contactNumber.trim().isEmpty
            ? null
            : _contactNumber.trim(),
        email: _email.trim().isEmpty ? null : _email.trim(),
        latitude: latitude,
        longitude: longitude,
      );

      final createdWasteBank = await context.read<ApiClient>().createWastebank(
        wasteBank,
        token: token,
      );
      if (!mounted) return;

      await _showSuccessDialog(createdWasteBank);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
        if (!mounted) return;
        await ensureLoggedIn(context);
        return;
      }

      _showMessage(
        'Gagal menambahkan bank sampah (${error.statusCode}): ${error.message}',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showSuccessDialog(WasteBank wasteBank) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bank sampah berhasil ditambahkan!'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Nama: ${wasteBank.name}'),
              Text('Alamat: ${wasteBank.address}'),
              Text('Nomor kontak: ${wasteBank.contactNumber ?? '-'}'),
              Text('Email: ${wasteBank.email ?? '-'}'),
              Text('Latitude: ${wasteBank.latitude}'),
              Text('Longitude: ${wasteBank.longitude}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _textField(
    String label, {
    required ValueChanged<String> onChanged,
    String? hint,
    int? maxLength,
    int maxLines = 1,
    int? minLines,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      maxLength: maxLength,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: maxLength == null ? null : '',
        alignLabelWithHint: maxLines > 1,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: reportSurface,
      appBar: AppBar(
        title: const Text('Waste Whistle'),
        backgroundColor: reportSurface,
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: _isSubmitting,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ReportBanner(
                  'Tambah Bank Sampah',
                  caption: 'DAFTAR BANK SAMPAH',
                ),
                Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(top: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _textField(
                          'Nama Bank Sampah *',
                          hint: 'Contoh: Bank Sampah Melati',
                          maxLength: 100,
                          onChanged: (value) => _name = value,
                          validator: _validateName,
                        ),
                        const SizedBox(height: 18),
                        _textField(
                          'Alamat *',
                          hint: 'Alamat lengkap bank sampah',
                          maxLines: 4,
                          minLines: 2,
                          onChanged: (value) => _address = value,
                          validator: _validateAddress,
                        ),
                        const SizedBox(height: 18),
                        _textField(
                          'Nomor Kontak',
                          hint: '08000000000',
                          maxLength: 15,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (value) => _contactNumber = value,
                          validator: _validateContactNumber,
                        ),
                        const SizedBox(height: 18),
                        _textField(
                          'Email',
                          hint: 'example@gmail.com',
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (value) => _email = value,
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Koordinat Bank Sampah *',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Text('Isi koordinat lokasi bank sampah.'),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: TextFormField(
                                  initialValue: _latitude,
                                  onChanged: (value) => _latitude = value,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Lintang',
                                    hintText: '-6.370246',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) => _validateCoordinate(
                                    value,
                                    label: 'Lintang',
                                    minimum: -90,
                                    maximum: 90,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: TextFormField(
                                  initialValue: _longitude,
                                  onChanged: (value) => _longitude = value,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Bujur',
                                    hintText: '106.827516',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) => _validateCoordinate(
                                    value,
                                    label: 'Bujur',
                                    minimum: -180,
                                    maximum: 180,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (_isSubmitting) const LinearProgressIndicator(),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: reportGreen,
                          ),
                          onPressed: _isSubmitting ? null : _submit,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            _isSubmitting
                                ? 'Menyimpan...'
                                : 'Simpan bank sampah',
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
