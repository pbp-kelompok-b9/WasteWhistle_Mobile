import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wastewhistle_mobile/models/waste_bank.dart';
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
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactNumberController = TextEditingController();
  final _emailController = TextEditingController();
  final _latitudeController = TextEditingController(
    text: WasteBank.defaultLatitude.toString(),
  );
  final _longitudeController = TextEditingController(
    text: WasteBank.defaultLongitude.toString(),
  );

  bool _isOsm = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _contactNumberController.dispose();
    _emailController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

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
    if (coordinate == null) return 'Masukkan $label yang valid.';
    if (coordinate < minimum || coordinate > maximum) {
      return '$label harus antara $minimum dan $maximum.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;

      var token = context.read<AuthState>().token;
      if (token == null) {
        if (!await ensureLoggedIn(context) || !mounted) return;
        token = context.read<AuthState>().token;
        if (token == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi login tidak tersedia.')),
          );
          return;
        }
      }

      final wasteBank = WasteBank(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        contactNumber: _contactNumberController.text.trim().isEmpty
            ? null
            : _contactNumberController.text.trim(),
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        isOsm: _isOsm,
        latitude: double.parse(_latitudeController.text.trim()),
        longitude: double.parse(_longitudeController.text.trim()),
      );

      final createdWasteBank = await context.read<ApiClient>().createWastebank(
        wasteBank,
        token: token,
      );
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Bank sampah berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Nama: ${createdWasteBank.name}'),
                Text('Alamat: ${createdWasteBank.address}'),
                Text('Nomor kontak: ${createdWasteBank.contactNumber ?? '-'}'),
                Text('Email: ${createdWasteBank.email ?? '-'}'),
                Text('Latitude: ${createdWasteBank.latitude}'),
                Text('Longitude: ${createdWasteBank.longitude}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _formKey.currentState!.reset();
                _nameController.clear();
                _addressController.clear();
                _contactNumberController.clear();
                _emailController.clear();
                _latitudeController.text = WasteBank.defaultLatitude.toString();
                _longitudeController.text = WasteBank.defaultLongitude
                    .toString();
                setState(() => _isOsm = false);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
        if (!mounted) return;
        await ensureLoggedIn(context);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menambahkan bank sampah (${error.statusCode}): ${error.message}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  InputDecoration _decoration(String label) =>
      InputDecoration(labelText: label, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Bank Sampah')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: _decoration('Nama bank sampah'),
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              validator: _validateName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: _decoration('Alamat'),
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              validator: _validateAddress,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contactNumberController,
              decoration: _decoration('Nomor kontak (opsional)'),
              keyboardType: TextInputType.phone,
              maxLength: 15,
              validator: _validateContactNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: _decoration('Email (opsional)'),
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Berasal dari OpenStreetMap'),
              value: _isOsm,
              onChanged: (value) => setState(() => _isOsm = value),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _latitudeController,
              decoration: _decoration('Latitude'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              validator: (value) => _validateCoordinate(
                value,
                label: 'Latitude',
                minimum: -90,
                maximum: 90,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _longitudeController,
              decoration: _decoration('Longitude'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              validator: (value) => _validateCoordinate(
                value,
                label: 'Longitude',
                minimum: -180,
                maximum: 180,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSubmitting ? 'Menyimpan...' : 'Simpan bank sampah',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
