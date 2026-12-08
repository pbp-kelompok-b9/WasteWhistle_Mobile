import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/waste_report.dart';
import '../widgets/reporting/report_form.dart';
import '../services/auth_state.dart';
import '../services/report_api_client.dart';
import '../widgets/auth_guard.dart';

class ReportWastePage extends StatefulWidget {
  const ReportWastePage({super.key, this.tabIndex = 0, this.api});
  final int tabIndex;
  final ReportApiClient? api;

  @override
  State<ReportWastePage> createState() => _ReportWastePageState();
}

class _ReportWastePageState extends State<ReportWastePage> {
  late final ReportApiClient api = widget.api ?? ReportApiClient.shared;
  List<WasteReport>? rows;
  String? error;
  bool busy = false, shared = false;
  int page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _ensureSession();
    });
  }

  Future<void> _ensureSession() async {
    final loggedIn = await ensureLoggedIn(context);
    if (!mounted) return;
    final auth = context.read<AuthState>();
    final token = auth.token;
    if (!loggedIn || token == null) {
      api.signOut();
      setState(() {
        rows = null;
        shared = false;
        page = 0;
      });
      return;
    }
    api.useSession(token: token, canModerate: auth.isStaff);
    await load();
  }

  Future<void> failure(Object e) async {
    if (!mounted) return;
    if (e is ReportApiException && e.statusCode == 401) {
      api.signOut();
      await context.read<AuthState>().logout();
      if (!mounted) return;
    }
    setState(() {
      error = e is ReportApiException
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
      final items = await api.getReports(shared: shared);
      if (mounted) {
        setState(() {
          rows = items;
          page = math.min(page, math.max(0, (items.length - 1) ~/ 10));
        });
      }
    } catch (e) {
      await failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _setShared(bool value) {
    if (busy || shared == value) return;
    setState(() {
      shared = value;
      rows = null;
      page = 0;
    });
    load();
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
          behavior: SnackBarBehavior.floating,
          content: Text(
            item == null ? 'Laporan terkirim.' : 'Perubahan tersimpan.',
            style: GoogleFonts.plusJakartaSans(fontSize: 12),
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
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          remove ? 'Hapus laporan?' : 'Tandai selesai?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: const Color(0xff101f19),
          ),
        ),
        content: Text(
          remove ? 'Hapus “${item.title}”?' : 'Tandai “${item.title}” selesai?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xff2a3b33),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xff64766d),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  remove ? const Color(0xffdc2626) : reportGreen,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              remove ? 'Hapus' : 'Selesai',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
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
        await api.deleteReport(item.id);
      } else {
        await api.resolveReport(item.id);
      }
      if (mounted) await load();
    } catch (e) {
      await failure(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> viewPhoto(WasteReport item) async {
    final photo = api.getReportPhoto(item.id);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          item.title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: const Color(0xff101f19),
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 380),
          child: FutureBuilder(
            future: photo,
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  snap.error.toString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: const Color(0xffdc2626),
                  ),
                );
              }
              if (!snap.hasData) {
                return const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(color: reportGreen),
                  ),
                );
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InteractiveViewer(
                  child: Image.memory(snap.requireData, fit: BoxFit.contain),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Tutup',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: reportGreen,
              ),
            ),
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

  Widget _buildScopeSwitch({required bool expand}) {
    Widget tab(String label, bool target) {
      final active = shared == target;
      final pill = GestureDetector(
        onTap: busy ? null : () => _setShared(target),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active ? const Color(0xffdcf3e4) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active
                  ? const Color(0xff0c4a35)
                  : const Color(0xff64766d),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: pill) : pill;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xfff8fbf9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffe2ede6)),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          tab('Laporan Saya', false),
          tab('Semua Warga', true),
        ],
      ),
    );
  }

  Widget _buildToolbar(bool isWide) {
    final addButton = SizedBox(
      height: 44,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: reportGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        onPressed: busy ? null : () => editor(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(
          'Tambah laporan',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );

    final refreshButton = Tooltip(
      message: 'Muat ulang',
      child: Material(
        color: const Color(0xfff8fbf9),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: busy ? null : load,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xffe2ede6)),
            ),
            child: Icon(
              Icons.refresh_rounded,
              size: 19,
              color: busy ? const Color(0xff8ca096) : const Color(0xff101f19),
            ),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffe2ede6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A002115),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: isWide
          ? Row(
              children: [
                if (api.canModerate) ...[
                  _buildScopeSwitch(expand: false),
                  const Spacer(),
                ] else
                  Expanded(child: addButton),
                if (api.canModerate) ...[
                  refreshButton,
                  const SizedBox(width: 10),
                  addButton,
                ] else ...[
                  const SizedBox(width: 10),
                  refreshButton,
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: addButton),
                    const SizedBox(width: 10),
                    refreshButton,
                  ],
                ),
                if (api.canModerate) ...[
                  const SizedBox(height: 10),
                  _buildScopeSwitch(expand: true),
                ],
              ],
            ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = const Color(0xff0c4a35),
    Color background = const Color(0xfff8fbf9),
    Color border = const Color(0xffe2ede6),
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget card(WasteReport item) {
    final hasActions = (item.hasPhoto && (item.isMine || api.canModerate)) ||
        item.isMine ||
        (!item.isResolved && (item.isMine || api.canModerate)) ||
        (item.isMine || api.canModerate);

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: item.isResolved
                      ? const Color(0xffdcf3e4)
                      : const Color(0xfffef3c7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.isResolved ? 'Selesai' : 'Belum selesai',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: item.isResolved
                        ? const Color(0xff0c4a35)
                        : const Color(0xffb45309),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                item.dateLabel,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xff8ca096),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xff101f19),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.description,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              height: 1.45,
              color: const Color(0xff2a3b33),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
                      size: 13,
                      color: Color(0xffdc2626),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${item.latitude.toStringAsFixed(5)}, ${item.longitude.toStringAsFixed(5)}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xff115d3f),
                      ),
                    ),
                  ],
                ),
              ),
              if (item.locationNote.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xfff8fbf9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xffe2ede6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.signpost_outlined,
                        size: 13,
                        color: Color(0xff64766d),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item.locationNote,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xff64766d),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (hasActions) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: Color(0xffe2ede6)),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (item.hasPhoto && (item.isMine || api.canModerate))
                  _actionChip(
                    icon: Icons.image_outlined,
                    label: 'Foto',
                    onTap: () => viewPhoto(item),
                  ),
                if (item.isMine)
                  _actionChip(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    onTap: () => editor(item),
                  ),
                if (!item.isResolved && (item.isMine || api.canModerate))
                  _actionChip(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Selesai',
                    background: const Color(0xffdcf3e4),
                    border: const Color(0xffc4e8d3),
                    onTap: () => change(item, remove: false),
                  ),
                if (item.isMine || api.canModerate)
                  _actionChip(
                    icon: Icons.delete_outline_rounded,
                    label: 'Hapus',
                    color: const Color(0xffdc2626),
                    background: const Color(0xfffde8e8),
                    border: const Color(0xfffecaca),
                    onTap: () => change(item, remove: true),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReportGrid(List<WasteReport> visible, bool isWide) {
    if (!isWide) {
      return Column(
        children: [
          for (int i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            card(visible[i]),
          ],
        ],
      );
    }

    final rowsList = <Widget>[];
    for (int i = 0; i < visible.length; i += 2) {
      if (i > 0) rowsList.add(const SizedBox(height: 14));
      rowsList.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: card(visible[i])),
            const SizedBox(width: 14),
            Expanded(
              child: i + 1 < visible.length
                  ? card(visible[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(children: rowsList);
  }

  @override
  Widget build(BuildContext context) {
    final items = rows ?? [];
    final visible = items.skip(page * 10).take(10).toList();
    final totalPages = (items.length + 9) ~/ 10;

    return Scaffold(
      backgroundColor: reportSurface,
      appBar: AppBar(
        backgroundColor: reportSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: BackButton(
          color: const Color(0xff101f19),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;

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
                    const ReportBanner(
                      'Laporan Saya',
                      caption: 'PELAPORAN SAMPAH',
                    ),
                    const SizedBox(height: 14),
                    if (error != null)
                      Semantics(
                        liveRegion: true,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xfffde8e8),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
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
                        ),
                      ),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(color: reportGreen),
                      ),
                    if (!api.signedIn)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xffe2ede6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Masuk ke Waste Whistle',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: const Color(0xff101f19),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Masuk untuk mengelola laporan.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                color: const Color(0xff64766d),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: reportGreen,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: busy ? null : _ensureSession,
                              child: Text(
                                'Masuk',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      _buildToolbar(isWide),
                      const SizedBox(height: 14),
                      if (rows != null && items.isEmpty && !busy)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 32,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xfff8fbf9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xffc4e8d3),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.inbox_outlined,
                                size: 28,
                                color: Color(0xff8ca096),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Belum ada laporan.',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xff64766d),
                                ),
                              ),
                            ],
                          ),
                        ),
                      AbsorbPointer(
                        absorbing: busy,
                        child: _buildReportGrid(visible, isWide),
                      ),
                      if (items.length > 10) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.outlined(
                              style: IconButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xffe2ede6),
                                ),
                                backgroundColor: Colors.white,
                              ),
                              tooltip: 'Sebelumnya',
                              onPressed: !busy && page > 0
                                  ? () => setState(() => page--)
                                  : null,
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                '${page + 1} / $totalPages',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xff101f19),
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              style: IconButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xffe2ede6),
                                ),
                                backgroundColor: Colors.white,
                              ),
                              tooltip: 'Berikutnya',
                              onPressed: !busy && (page + 1) * 10 < items.length
                                  ? () => setState(() => page++)
                                  : null,
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
