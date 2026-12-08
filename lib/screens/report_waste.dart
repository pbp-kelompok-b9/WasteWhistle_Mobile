import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../reporting/report_api.dart';
import '../reporting/report_form.dart';
import '../widgets/bottom_navigation.dart';

class ReportWastePage extends StatefulWidget {
  const ReportWastePage({super.key, this.tabIndex = 0, this.api});
  final int tabIndex;
  final ReportApi? api;
  @override
  State<ReportWastePage> createState() => _ReportWastePageState();
}

class _ReportWastePageState extends State<ReportWastePage> {
  late final ReportApi api = widget.api ?? ReportApi.shared;
  final username = TextEditingController(), password = TextEditingController();
  List<WasteReport>? rows;
  String? error;
  bool busy = false, shared = false;
  int page = 0;

  @override
  void initState() {
    super.initState();
    if (api.signedIn) load();
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  void failure(Object e) {
    if (!mounted) return;
    setState(() {
      error = e is ReportError
          ? e.message
          : 'Respons server tidak dapat dibaca.';
      if (!api.signedIn) {
        rows = null;
        shared = false;
        page = 0;
      }
    });
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final items = await api.reports(shared: shared);
      if (mounted) {
        setState(() {
          rows = items;
          page = math.min(page, math.max(0, (items.length - 1) ~/ 10));
        });
      }
    } catch (e) {
      failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> login() async {
    if (busy) return;
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      setState(
        () => error = 'Isi nama pengguna dan kata sandi akun WasteWhistle.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.login(username.text.trim(), password.text);
      if (!mounted) return;
      password.clear();
      await load();
    } catch (e) {
      failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editor([WasteReport? item]) async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) =>
            ReportEditor(api: api, tabIndex: widget.tabIndex, report: item),
      ),
    );
    if (!mounted) return;
    if (result is int) {
      Navigator.pop(context, result);
      return;
    }
    if (!api.signedIn) {
      setState(() {
        rows = null;
        page = 0;
        shared = false;
      });
      return;
    }
    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item == null ? 'Laporan berhasil dikirim.' : 'Perubahan tersimpan.',
          ),
        ),
      );
      if (item == null) {
        page = 0;
        shared = false;
      }
      await load();
    }
  }

  Future<void> change(WasteReport item, {required bool remove}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(remove ? 'Hapus laporan?' : 'Tandai selesai?'),
        content: Text(
          remove
              ? 'Laporan “${item.title}” dan foto buktinya akan dihapus.'
              : 'Titik sampah “${item.title}” sudah ditangani?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(remove ? 'Ya, hapus' : 'Ya, selesai'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (remove) {
        await api.delete(item.id);
      } else {
        await api.resolve(item.id);
      }
      if (mounted) await load();
    } catch (e) {
      failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> viewPhoto(WasteReport item) async {
    final photo = api.photo(item.id);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.title),
        content: FutureBuilder(
          future: photo,
          builder: (context, snap) {
            if (snap.hasError) return Text(snap.error.toString());
            if (!snap.hasData) {
              return const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return InteractiveViewer(
              child: Image.memory(snap.requireData, fit: BoxFit.contain),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    if (mounted && !api.signedIn) {
      setState(() {
        rows = null;
        shared = false;
        page = 0;
      });
    }
  }

  Widget card(WasteReport item) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.resolved ? 'Selesai' : 'Belum selesai',
            style: TextStyle(
              color: item.resolved ? reportGreen : Colors.deepOrange,
            ),
          ),
          Text(item.title, style: Theme.of(context).textTheme.titleMedium),
          Text(item.dateLabel),
          const SizedBox(height: 8),
          Text(item.description),
          if (item.note.isNotEmpty) Text(item.note),
          Text('${item.latitude}, ${item.longitude}'),
          Wrap(
            spacing: 4,
            children: [
              if (item.hasPhoto && (item.mine || api.canModerate))
                TextButton(
                  onPressed: () => viewPhoto(item),
                  child: const Text('Lihat foto'),
                ),
              if (item.mine)
                TextButton(
                  onPressed: () => editor(item),
                  child: const Text('Edit'),
                ),
              if (!item.resolved && (item.mine || api.canModerate))
                TextButton(
                  onPressed: () => change(item, remove: false),
                  child: const Text('Tandai selesai'),
                ),
              if (item.mine || api.canModerate)
                TextButton(
                  onPressed: () => change(item, remove: true),
                  child: const Text('Hapus'),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final items = rows ?? [];
    return Scaffold(
      backgroundColor: reportSurface,
      appBar: AppBar(
        backgroundColor: reportSurface,
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        title: Row(
          children: [
            SvgPicture.asset('assets/icons/favicon.svg', width: 24),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Waste Whistle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (api.signedIn)
            IconButton(
              tooltip: 'Keluar dari Reporting',
              icon: const Icon(Icons.logout),
              onPressed: busy
                  ? null
                  : () => setState(() {
                      api.signOut();
                      rows = null;
                      shared = false;
                      page = 0;
                      error = null;
                      username.clear();
                    }),
            ),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: widget.tabIndex,
        onTap: (i) => Navigator.pop(context, i),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ReportBanner('Laporan Saya', caption: 'PELAPORAN SAMPAH'),
                const SizedBox(height: 12),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (busy) const LinearProgressIndicator(),
                if (!api.signedIn)
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Masuk dengan akun WasteWhistle',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          TextField(
                            controller: username,
                            enabled: !busy,
                            decoration: const InputDecoration(
                              labelText: 'Nama pengguna',
                            ),
                            textInputAction: TextInputAction.next,
                          ),
                          TextField(
                            controller: password,
                            enabled: !busy,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Kata sandi',
                            ),
                            onSubmitted: (_) => login(),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: busy ? null : login,
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: reportGreen,
                          ),
                          onPressed: busy ? null : () => editor(),
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah laporan'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Muat ulang',
                        onPressed: busy ? null : load,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  if (api.canModerate)
                    SwitchListTile(
                      title: const Text('Tampilkan laporan semua warga'),
                      value: shared,
                      onChanged: busy
                          ? null
                          : (v) {
                              setState(() {
                                shared = v;
                                rows = null;
                                page = 0;
                              });
                              load();
                            },
                    ),
                  if (rows != null && items.isEmpty && !busy)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('Belum ada laporan.'),
                    ),
                  AbsorbPointer(
                    absorbing: busy,
                    child: Column(
                      children: items
                          .skip(page * 10)
                          .take(10)
                          .map(card)
                          .toList(),
                    ),
                  ),
                  if (items.length > 10)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Halaman sebelumnya',
                          onPressed: !busy && page > 0
                              ? () => setState(() => page--)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text('${page + 1} / ${(items.length + 9) ~/ 10}'),
                        IconButton(
                          tooltip: 'Halaman berikutnya',
                          onPressed: !busy && (page + 1) * 10 < items.length
                              ? () => setState(() => page++)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
