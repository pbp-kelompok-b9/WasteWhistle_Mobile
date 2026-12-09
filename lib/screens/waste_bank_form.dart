import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:wastewhistle_mobile/models/waste_bank.dart';
import 'package:wastewhistle_mobile/services/auth_state.dart';
import 'package:wastewhistle_mobile/services/directory_api_client.dart';
import 'package:wastewhistle_mobile/widgets/auth_guard.dart';
import 'package:wastewhistle_mobile/widgets/reporting/report_form.dart';
import 'package:wastewhistle_mobile/widgets/reporting/report_map.dart';

class WasteBankFormPage extends StatefulWidget {
  const WasteBankFormPage({super.key, this.wasteBank});

  final WasteBank? wasteBank;

  @override
  State<WasteBankFormPage> createState() => _WasteBankFormPageState();
}

class _WasteBankFormPageState extends State<WasteBankFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.wasteBank?.name ?? '',
  );
  late final _addressController = TextEditingController(
    text: widget.wasteBank?.address ?? '',
  );
  late final _contactController = TextEditingController(
    text: widget.wasteBank?.contactNumber ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.wasteBank?.email ?? '',
  );
  late final _latController = TextEditingController(
    text: widget.wasteBank?.latitude.toString() ?? '',
  );
  late final _lonController = TextEditingController(
    text: widget.wasteBank?.longitude.toString() ?? '',
  );

  double? _pinLat;
  double? _pinLon;
  bool _isSubmitting = false;
  bool _leaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onTextChanged);
    _pinLat = widget.wasteBank?.latitude;
    _pinLon = widget.wasteBank?.longitude;
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onTextChanged);
    for (final controller in [
      _nameController,
      _addressController,
      _contactController,
      _emailController,
      _latController,
      _lonController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setPin(double latitude, double longitude) {
    _latController.text = latitude.toStringAsFixed(6);
    _lonController.text = longitude.toStringAsFixed(6);
    _pinLat = latitude;
    _pinLon = longitude;
  }

  void _onManualCoordinateChanged(String _) {
    final latValid =
        _validateCoordinate(
          _latController.text,
          label: 'Lintang',
          minimum: -90,
          maximum: 90,
        ) ==
        null;
    final lonValid =
        _validateCoordinate(
          _lonController.text,
          label: 'Bujur',
          minimum: -180,
          maximum: 180,
        ) ==
        null;

    setState(() {
      if (latValid && lonValid) {
        _pinLat = double.parse(_latController.text.trim());
        _pinLon = double.parse(_lonController.text.trim());
      } else {
        _pinLat = null;
        _pinLon = null;
      }
    });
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
    FocusScope.of(context).unfocus();

    final latitude = double.tryParse(_latController.text.trim());
    final longitude = double.tryParse(_lonController.text.trim());
    if (latitude == null || longitude == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      if (!await ensureLoggedIn(context) || !mounted) return;

      var token = context.read<AuthState>().token;
      if (token == null) {
        if (!await ensureLoggedIn(context) || !mounted) return;
        token = context.read<AuthState>().token;
        if (token == null) {
          setState(() => _errorMessage = 'Sesi login tidak tersedia.');
          return;
        }
      }

      final contactText = _contactController.text.trim();
      final emailText = _emailController.text.trim();

      final wasteBank = WasteBank(
        id: widget.wasteBank?.id,
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        contactNumber: contactText.isEmpty ? null : contactText,
        email: emailText.isEmpty ? null : emailText,
        latitude: latitude,
        longitude: longitude,
      );

      final api = context.read<ApiClient>();
      final savedWasteBank = widget.wasteBank == null
          ? await api.createWastebank(wasteBank, token: token)
          : await api.updateWasteBank(
              widget.wasteBank!.id!,
              wasteBank,
              token: token,
            );
      if (!mounted) return;

      await _showSuccessDialog(savedWasteBank);
      if (mounted) {
        _leaving = true;
        Navigator.pop(context, true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
        if (!mounted) return;
        await ensureLoggedIn(context);
        return;
      }

      setState(() {
        _errorMessage =
            'Gagal ${widget.wasteBank == null ? 'menambahkan' : 'mengubah'} bank sampah (${error.statusCode}): ${error.message}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Terjadi kesalahan saat menyimpan data bank sampah. Coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showSuccessDialog(WasteBank wasteBank) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xffdcf3e4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
                color: Color(0xff0c4a35),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.wasteBank == null
                    ? 'Bank sampah ditambahkan'
                    : 'Bank sampah diperbarui',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: const Color(0xff101f19),
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  wasteBank.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: const Color(0xff101f19),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xfff8fbf9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xffe2ede6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Color(0xff2563eb),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${wasteBank.latitude.toStringAsFixed(6)}, ${wasteBank.longitude.toStringAsFixed(6)}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xff115d3f),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  wasteBank.address,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.45,
                    color: const Color(0xff2a3b33),
                  ),
                ),
                if (wasteBank.contactNumber != null &&
                    wasteBank.contactNumber!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Kontak: ${wasteBank.contactNumber}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: const Color(0xff64766d),
                    ),
                  ),
                ],
                if (wasteBank.email != null && wasteBank.email!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Email: ${wasteBank.email}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: const Color(0xff64766d),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: reportGreen,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Selesai',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
      alignLabelWithHint: true,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xfff8fbf9),
      labelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: const Color(0xff64766d),
      ),
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 12.5,
        color: const Color(0xff8ca096),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xffe2ede6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: reportGreen, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xffdc2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xffdc2626), width: 1.6),
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffe2ede6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E002115),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xffdcf3e4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: const Color(0xff0c4a35)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: const Color(0xff101f19),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: const Color(0xff64766d),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing],
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLocationSection(bool isCompactPhone) {
    final hasValidCoords = _pinLat != null && _pinLon != null;
    final coordFields = [
      TextFormField(
        controller: _latController,
        onChanged: _onManualCoordinateChanged,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xff101f19),
        ),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: _inputDecoration(
          label: 'Lintang *',
          hint: '-6.370246',
          prefixIcon: const Icon(
            Icons.explore_outlined,
            size: 18,
            color: Color(0xff64766d),
          ),
        ),
        validator: (value) => _validateCoordinate(
          value,
          label: 'Lintang',
          minimum: -90,
          maximum: 90,
        ),
      ),
      TextFormField(
        controller: _lonController,
        onChanged: _onManualCoordinateChanged,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xff101f19),
        ),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: _inputDecoration(
          label: 'Bujur *',
          hint: '106.827516',
          prefixIcon: const Icon(
            Icons.public_rounded,
            size: 18,
            color: Color(0xff64766d),
          ),
        ),
        validator: (value) => _validateCoordinate(
          value,
          label: 'Bujur',
          minimum: -180,
          maximum: 180,
        ),
      ),
    ];

    return _sectionCard(
      icon: Icons.location_on_outlined,
      title: 'Titik Lokasi Bank Sampah',
      subtitle: 'Ketuk peta untuk menandai titik atau isi koordinat manual.',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: hasValidCoords
              ? const Color(0xffdcf3e4)
              : const Color(0xfffef3c7),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          hasValidCoords ? 'Terpilih' : 'Wajib',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: hasValidCoords
                ? const Color(0xff0c4a35)
                : const Color(0xffb45309),
          ),
        ),
      ),
      children: [
        ReportMap(
          lat: _pinLat,
          lon: _pinLon,
          onPick: (lat, lon) => setState(() => _setPin(lat, lon)),
        ),
        const SizedBox(height: 12),
        if (isCompactPhone) ...[
          coordFields[0],
          const SizedBox(height: 10),
          coordFields[1],
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: coordFields[0]),
              const SizedBox(width: 10),
              Expanded(child: coordFields[1]),
            ],
          ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _addressController,
          maxLines: 3,
          minLines: 2,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            height: 1.45,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Alamat Lengkap *',
            hint: 'Jalan, kelurahan, kecamatan, dan kota bank sampah',
            prefixIcon: const Icon(
              Icons.place_outlined,
              size: 18,
              color: Color(0xff64766d),
            ),
          ),
          validator: _validateAddress,
        ),
      ],
    );
  }

  Widget _buildDetailsSection() {
    return _sectionCard(
      icon: Icons.account_balance_outlined,
      title: 'Informasi Bank Sampah',
      subtitle: 'Masukkan nama bank sampah serta kontak yang dapat dihubungi.',
      children: [
        TextFormField(
          controller: _nameController,
          maxLength: 100,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Nama Bank Sampah *',
            hint: 'Contoh: Bank Sampah Melati',
            prefixIcon: const Icon(
              Icons.storefront_outlined,
              size: 18,
              color: Color(0xff64766d),
            ),
          ),
          validator: _validateName,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, right: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_nameController.text.length}/100',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: const Color(0xff8ca096),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _contactController,
          maxLength: 15,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Nomor Kontak (Opsional)',
            hint: '081234567890',
            prefixIcon: const Icon(
              Icons.phone_outlined,
              size: 18,
              color: Color(0xff64766d),
            ),
          ),
          validator: _validateContactNumber,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Email (Opsional)',
            hint: 'banksampah@contoh.id',
            prefixIcon: const Icon(
              Icons.mail_outline_rounded,
              size: 18,
              color: Color(0xff64766d),
            ),
          ),
          validator: _validateEmail,
        ),
      ],
    );
  }

  Widget _buildSubmitSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffe2ede6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xfffde8e8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: Color(0xffdc2626),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xffdc2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_isSubmitting)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(color: reportGreen),
            ),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff64766d),
                    side: const BorderSide(color: Color(0xffe2ede6)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: Text(
                    'Batal',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: reportGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _isSubmitting
                        ? 'Menyimpan...'
                        : widget.wasteBank == null
                        ? 'Simpan Bank Sampah'
                        : 'Simpan perubahan',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting || _leaving,
      child: Scaffold(
        backgroundColor: reportSurface,
        appBar: AppBar(
          backgroundColor: reportSurface,
          elevation: 0,
          scrolledUnderElevation: 0.5,
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _isSubmitting,
            child: Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final isWide = width >= 760;
                  final isCompactPhone = width < 360;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          isWide ? 24 : 16,
                          8,
                          isWide ? 24 : 16,
                          24,
                        ),
                        children: [
                          ReportBanner(
                            widget.wasteBank == null
                                ? 'Tambah Bank Sampah'
                                : 'Edit Bank Sampah',
                            caption: 'DIREKTORI BANK SAMPAH',
                            subtitle: widget.wasteBank == null
                                ? 'Tandai titik lokasi bank sampah di peta dan lengkapi informasi kontaknya.'
                                : 'Perbarui lokasi dan informasi bank sampah.',
                          ),
                          const SizedBox(height: 16),
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: _buildLocationSection(false),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    children: [
                                      _buildDetailsSection(),
                                      const SizedBox(height: 16),
                                      _buildSubmitSection(),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _buildLocationSection(isCompactPhone),
                            const SizedBox(height: 14),
                            _buildDetailsSection(),
                            const SizedBox(height: 14),
                            _buildSubmitSection(),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
