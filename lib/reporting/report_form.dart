import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../widgets/bottom_navigation.dart';
import 'report_api.dart';
import 'report_map.dart';
import 'report_photo.dart';

const reportGreen = Color(0xff006c49);
const reportSurface = Color(0xfff7f9f8);

class ReportBanner extends StatelessWidget {
  const ReportBanner(this.title, {super.key, required this.caption});
  final String title, caption;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff103c31), Color(0xff08714e)],
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: const TextStyle(
              color: Color(0xffadedd2),
              letterSpacing: 1,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

class ReportEditor extends StatefulWidget {
  const ReportEditor({
    super.key,
    required this.api,
    required this.tabIndex,
    this.report,
  });
  final ReportApi api;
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

  @override
  void initState() {
    super.initState();
    submissionId = newSubmissionId();
    final old = widget.report;
    if (old != null) {
      title.text = old.title;
      description.text = old.description;
      note.text = old.note;
      setPin(old.latitude, old.longitude);
    }
  }

  void setPin(double a, double b) {
    lat.text = a.toStringAsFixed(6);
    lon.text = b.toStringAsFixed(6);
    pinLat = a;
    pinLon = b;
  }

  @override
  void dispose() {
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
          () => error = 'Foto tidak dapat dibuka. Pilih gambar lain dari galeri Android atau iOS.',
        );
      }
    } finally {
      if (mounted) setState(() => choosing = false);
    }
  }

  Future<void> preview() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pratinjau laporan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.text.trim(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('${lat.text}, ${lon.text}'),
              if (note.text.trim().isNotEmpty) Text(note.text.trim()),
              const SizedBox(height: 12),
              Text(description.text.trim()),
              if (selectedPhoto != null)
                Image.memory(selectedPhoto!, height: 120),
              if (selectedPhoto == null &&
                  editing &&
                  widget.report!.hasPhoto &&
                  !removePhoto)
                const Text('Foto tersimpan disertakan.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(editing ? 'Simpan perubahan' : 'Kirim laporan'),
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
      await widget.api.save({
        'title': title.text.trim(),
        'description': description.text.trim(),
        'location_note': note.text.trim(),
        'latitude': double.parse(lat.text).toStringAsFixed(6),
        'longitude': double.parse(lon.text).toStringAsFixed(6),
        if (!editing) 'submission_id': submissionId,
        if (selectedPhoto != null) 'photo': base64Encode(selectedPhoto!),
        if (editing && removePhoto) 'photo': null,
      }, id: widget.report?.id);
      if (mounted) {
        leaving = true;
        Navigator.of(context).pop(true);
      }
    } on ReportError catch (e) {
      if (mounted) {
        setState(() {
          conflict = e.status == 409 && !editing;
          error = e.status == 401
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

  Widget textField(
    String label,
    TextEditingController controller,
    int max, {
    String? hint,
    bool optional = false,
    int lines = 1,
  }) => TextFormField(
    controller: controller,
    maxLength: max,
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
      alignLabelWithHint: true,
      border: const OutlineInputBorder(),
    ),
    validator: (s) =>
        !optional && (s ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
  );

  @override
  Widget build(BuildContext context) {
    final hasOld = widget.report?.hasPhoto == true && !removePhoto;
    final locked = busy || choosing;
    return PopScope(
      canPop: !busy || leaving,
      child: Scaffold(
        backgroundColor: reportSurface,
        appBar: AppBar(
          title: const Text('Waste Whistle'),
          backgroundColor: reportSurface,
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
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ReportBanner(
                    editing ? 'Edit Laporan' : 'Lapor Timbunan Sampah',
                    caption: 'LAPOR TITIK SAMPAH',
                  ),
                  Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(top: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          textField(
                            'Judul Laporan *',
                            title,
                            120,
                            hint: 'Contoh: Tumpukan sampah di pinggir kali',
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Titik Lokasi Sampah *',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Text('Ketuk peta atau isi koordinat.'),
                          const SizedBox(height: 8),
                          ReportMap(
                            lat: pinLat,
                            lon: pinLon,
                            onPick: (a, b) => setState(() => setPin(a, b)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final pair in [
                                (lat, 'Lintang', 90),
                                (lon, 'Bujur', 180),
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: TextFormField(
                                      controller: pair.$1,
                                      onChanged: manualPin,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                            signed: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: pair.$2,
                                        errorMaxLines: 3,
                                      ),
                                      validator: (v) => coordinate(v, pair.$3),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          textField(
                            'Patokan Lokasi / Catatan Landmark',
                            note,
                            200,
                            optional: true,
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Unggah Foto Bukti Sampah',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (selectedPhoto != null)
                            Image.memory(
                              selectedPhoto!,
                              height: 140,
                              fit: BoxFit.contain,
                            ),
                          if (hasOld && selectedPhoto == null)
                            const Text(
                              'Foto dari laporan sebelumnya tersimpan.',
                            ),
                          OutlinedButton.icon(
                            onPressed: selectPhoto,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                            label: Text(
                              choosing
                                  ? 'Membaca foto…'
                                  : hasOld || selectedPhoto != null
                                  ? 'Ganti foto'
                                  : 'Pilih foto dari galeri',
                            ),
                          ),
                          if (selectedPhoto != null || hasOld)
                            TextButton(
                              onPressed: () => setState(() {
                                selectedPhoto = null;
                                removePhoto = true;
                              }),
                              child: const Text('Hapus foto'),
                            ),
                          const SizedBox(height: 18),
                          textField(
                            'Deskripsi Tambahan *',
                            description,
                            2000,
                            lines: 4,
                            hint: 'Ceritakan kondisi sampah di lokasi.',
                          ),
                          if (!editing)
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              padding: const EdgeInsets.all(12),
                              color: const Color(0xffd5fae8),
                              child: const Text(
                                '✧  +10 Eco-Points per laporan baru',
                              ),
                            ),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                error!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          if (conflict)
                            TextButton(
                              onPressed: () => setState(() {
                                submissionId = newSubmissionId();
                                conflict = false;
                                error = null;
                              }),
                              child: const Text('Gunakan sebagai laporan baru'),
                            ),
                          if (busy) const LinearProgressIndicator(),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: reportGreen,
                            ),
                            onPressed: locked ? null : preview,
                            icon: const Icon(Icons.send_outlined),
                            label: const Text('Lihat pratinjau'),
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
      ),
    );
  }
}
