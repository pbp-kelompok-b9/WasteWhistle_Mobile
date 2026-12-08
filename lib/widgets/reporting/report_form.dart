import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:wastewhistle_mobile/models/waste_report.dart';
import 'package:wastewhistle_mobile/services/report_api_client.dart';
import 'package:wastewhistle_mobile/widgets/bottom_navigation.dart';
import 'report_map.dart';
import 'report_photo.dart';

const reportGreen = Color(0xff006c49);
const reportSurface = Color(0xfff7f9f8);

class ReportBanner extends StatelessWidget {
  const ReportBanner(
    this.title, {
    super.key,
    required this.caption,
    this.subtitle,
    this.showRewardBadge = false,
  });

  final String title, caption;
  final String? subtitle;
  final bool showRewardBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff103c31), Color(0xff08714e)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A08714E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  caption,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xffadedd2),
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800,
                    fontSize: 10.5,
                  ),
                ),
              ),
              if (showRewardBadge) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffdcf3e4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+10 Eco-Points',
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xff0c4a35),
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xffd5fae8),
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReportEditor extends StatefulWidget {
  const ReportEditor({
    super.key,
    required this.api,
    required this.tabIndex,
    this.report,
  });

  final ReportApiClient api;
  final WasteReport? report;
  final int tabIndex;

  @override
  State<ReportEditor> createState() => _ReportEditorState();
}

class _ReportEditorState extends State<ReportEditor> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(),
      note = TextEditingController(),
      description = TextEditingController();
  final lat = TextEditingController(), lon = TextEditingController();

  double? pinLat, pinLon;
  Uint8List? selectedPhoto;
  bool removePhoto = false, busy = false, choosing = false, leaving = false;
  bool conflict = false;
  late String submissionId;
  String? error;

  bool get editing => widget.report != null;
  bool get locked => busy || choosing;

  @override
  void initState() {
    super.initState();
    submissionId = newSubmissionId();
    final old = widget.report;
    if (old != null) {
      title.text = old.title;
      description.text = old.description;
      note.text = old.locationNote;
      setPin(old.latitude, old.longitude);
    }
    title.addListener(_onTextChanged);
    description.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void setPin(double a, double b) {
    lat.text = a.toStringAsFixed(6);
    lon.text = b.toStringAsFixed(6);
    pinLat = a;
    pinLon = b;
  }

  @override
  void dispose() {
    title.removeListener(_onTextChanged);
    description.removeListener(_onTextChanged);
    for (final field in [title, note, description, lat, lon]) {
      field.dispose();
    }
    super.dispose();
  }

  String? coordinate(String? value, int range) {
    final input = (value ?? '').trim();
    final number = double.tryParse(input);
    if (number == null ||
        !number.isFinite ||
        number.abs() > range ||
        !RegExp(r'^[-+]?(?:\d+(?:\.\d{0,6})?|\.\d{1,6})$').hasMatch(input)) {
      return 'Rentang −$range s.d. $range, maks. 6 desimal.';
    }
    return null;
  }

  void manualPin(String _) {
    if (coordinate(lat.text, 90) == null && coordinate(lon.text, 180) == null) {
      setState(() {
        pinLat = double.parse(lat.text);
        pinLon = double.parse(lon.text);
      });
    } else {
      setState(() {
        pinLat = null;
        pinLon = null;
      });
    }
  }

  Future<void> selectPhoto() async {
    setState(() {
      choosing = true;
      error = null;
    });
    try {
      final photo = await pickReportPhoto();
      if (mounted && photo != null) {
        setState(() {
          selectedPhoto = photo;
          removePhoto = false;
        });
      }
    } on PlatformException catch (e) {
      if (mounted) setState(() => error = e.message ?? 'Gagal membaca foto.');
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Foto tidak dapat dibuka. Pilih gambar lain dari galeri Android atau iOS.',
        );
      }
    } finally {
      if (mounted) setState(() => choosing = false);
    }
  }

  Future<void> preview() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final hasOld = widget.report?.hasPhoto == true && !removePhoto;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
                Icons.fact_check_outlined,
                size: 18,
                color: Color(0xff0c4a35),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pratinjau laporan',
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
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.text.trim(),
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
                        color: Color(0xffdc2626),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${lat.text}, ${lon.text}',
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
                if (note.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.signpost_outlined,
                        size: 14,
                        color: Color(0xff64766d),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          note.text.trim(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: const Color(0xff64766d),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  description.text.trim(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.45,
                    color: const Color(0xff2a3b33),
                  ),
                ),
                if (selectedPhoto != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      selectedPhoto!,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ] else if (hasOld) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Foto tersimpan disertakan.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xff0c4a35),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Kembali edit',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xff64766d),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: reportGreen,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              editing ? 'Simpan perubahan' : 'Kirim laporan',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (!mounted || accepted != true) return;
    setState(() {
      busy = true;
      error = null;
    });

    try {
      final payload = <String, dynamic>{
        'title': title.text.trim(),
        'description': description.text.trim(),
        'location_note': note.text.trim(),
        'latitude': double.parse(lat.text).toStringAsFixed(6),
        'longitude': double.parse(lon.text).toStringAsFixed(6),
        if (!editing) 'submission_id': submissionId,
        if (selectedPhoto != null) 'photo': base64Encode(selectedPhoto!),
        if (editing && removePhoto) 'photo': null,
      };

      if (editing) {
        await widget.api.updateReport(widget.report!.id, payload);
      } else {
        await widget.api.createReport(payload);
      }

      if (mounted) {
        leaving = true;
        Navigator.of(context).pop(true);
      }
    } on ReportApiException catch (e) {
      if (mounted) {
        setState(() {
          conflict = e.statusCode == 409 && !editing;
          error = e.statusCode == 401
              ? 'Sesi berakhir. Kembali ke Laporan Saya untuk masuk lagi.'
              : e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Respons server tidak dikenali. Coba lagi dengan data yang sama.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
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
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLocationSection(bool isCompactPhone) {
    final hasValidCoords = pinLat != null && pinLon != null;
    final coordFields = [
      TextFormField(
        controller: lat,
        onChanged: manualPin,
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
          hint: '-6.208800',
          prefixIcon: const Icon(
            Icons.explore_outlined,
            size: 18,
            color: Color(0xff64766d),
          ),
        ),
        validator: (v) => coordinate(v, 90),
      ),
      TextFormField(
        controller: lon,
        onChanged: manualPin,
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
          hint: '106.845600',
          prefixIcon: const Icon(
            Icons.public_rounded,
            size: 18,
            color: Color(0xff64766d),
          ),
        ),
        validator: (v) => coordinate(v, 180),
      ),
    ];

    return _sectionCard(
      icon: Icons.location_on_outlined,
      title: 'Titik Lokasi Sampah',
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
          lat: pinLat,
          lon: pinLon,
          onPick: (a, b) => setState(() => setPin(a, b)),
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
          controller: note,
          maxLength: 200,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Patokan Lokasi / Catatan Landmark',
            hint: 'Contoh: Depan gang mawar / dekat jembatan kali',
            prefixIcon: const Icon(
              Icons.signpost_outlined,
              size: 18,
              color: Color(0xff64766d),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsSection(bool hasOld) {
    return _sectionCard(
      icon: Icons.description_outlined,
      title: 'Detail Laporan',
      subtitle: 'Berikan judul singkat dan penjelasan kondisi di lapangan.',
      children: [
        TextFormField(
          controller: title,
          maxLength: 120,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Judul Laporan *',
            hint: 'Contoh: Tumpukan sampah di pinggir kali',
          ),
          validator: (s) => (s ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, right: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${title.text.length}/120',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: const Color(0xff8ca096),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: description,
          maxLength: 2000,
          maxLines: 4,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            height: 1.45,
            color: const Color(0xff101f19),
          ),
          decoration: _inputDecoration(
            label: 'Deskripsi Tambahan *',
            hint: 'Ceritakan jenis sampah, perkiraan ukuran, dan dampaknya.',
          ),
          validator: (s) => (s ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, right: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${description.text.length}/2000',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: const Color(0xff8ca096),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Foto Bukti Sampah',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: const Color(0xff101f19),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '(Opsional)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                color: const Color(0xff8ca096),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (selectedPhoto != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 200),
              color: const Color(0xfff0f6f2),
              child: Image.memory(
                selectedPhoto!,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ] else if (hasOld) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xffdcf3e4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.image_outlined,
                  size: 16,
                  color: Color(0xff0c4a35),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Foto dari laporan sebelumnya tersimpan.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xff0c4a35),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff0c4a35),
                side: const BorderSide(color: Color(0xffc4e8d3)),
                backgroundColor: const Color(0xfff8fbf9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              onPressed: selectPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(
                choosing
                    ? 'Membaca foto…'
                    : hasOld || selectedPhoto != null
                        ? 'Ganti foto'
                        : 'Pilih foto dari galeri',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (selectedPhoto != null || hasOld)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xffe5484d),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () => setState(() {
                  selectedPhoto = null;
                  removePhoto = true;
                }),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  'Hapus foto',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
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
          if (!editing)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xffdcf3e4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    size: 16,
                    color: Color(0xff0c4a35),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Dapatkan +10 Eco-Points setelah laporan baru dikirim.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xff0c4a35),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xfffde8e8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                          error!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xffdc2626),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (conflict) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        submissionId = newSubmissionId();
                        conflict = false;
                        error = null;
                      }),
                      child: Text(
                        'Gunakan sebagai laporan baru',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xff0c4a35),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (busy)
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
                  onPressed: () => Navigator.pop(context),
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
                  onPressed: locked ? null : preview,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: Text(
                    'Lihat pratinjau',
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
    final hasOld = widget.report?.hasPhoto == true && !removePhoto;

    return PopScope(
      canPop: !busy || leaving,
      child: Scaffold(
        backgroundColor: reportSurface,
        appBar: AppBar(
          backgroundColor: reportSurface,
          elevation: 0,
          scrolledUnderElevation: 0.5,
        ),
        bottomNavigationBar: IgnorePointer(
          ignoring: locked,
          child: AppBottomNavigation(
            currentIndex: widget.tabIndex,
            onTap: (i) => Navigator.pop(context, i),
          ),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: locked,
            child: Form(
              key: form,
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
                            editing
                                ? 'Edit Laporan'
                                : 'Lapor Timbunan Sampah',
                            caption: 'LAPOR TITIK SAMPAH',
                            subtitle: editing
                                ? 'Perbarui informasi titik lokasi atau detail kondisi sampah.'
                                : 'Tandai titik lokasi sampah di peta agar segera ditindaklanjuti.',
                            showRewardBadge: !editing,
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
                                      _buildDetailsSection(hasOld),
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
                            _buildDetailsSection(hasOld),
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
