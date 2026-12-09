import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wastewhistle_mobile/models/waste_report.dart';
import 'package:wastewhistle_mobile/services/report_api_client.dart';
import 'package:wastewhistle_mobile/widgets/reporting/report_photo_preview.dart';

class ReportListSection extends StatefulWidget {
  final List<WasteReport> reports;
  final Set<int> myReportIds;
  final bool isStaff;
  final bool isLoading;
  final double maxListHeight;
  final ReportApiClient? api;
  final ValueChanged<WasteReport>? onSelectReport;
  final Future<void> Function(WasteReport report)? onResolveReport;
  final Future<void> Function(WasteReport report)? onDeleteReport;

  const ReportListSection({
    super.key,
    required this.reports,
    this.myReportIds = const {},
    this.isStaff = false,
    this.isLoading = false,
    this.maxListHeight = 440,
    this.api,
    this.onSelectReport,
    this.onResolveReport,
    this.onDeleteReport,
  });

  @override
  State<ReportListSection> createState() => _ReportListSectionState();
}

class _ReportListSectionState extends State<ReportListSection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatRelativeTime(DateTime dt) {
    final local = dt.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 30) return '${diff.inDays} hari lalu';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2EDE6), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12002115),
            blurRadius: 12,
            spreadRadius: 1,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Laporan Terbaru',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: const Color(0xFF101F19),
                ),
              ),
              Text(
                '${widget.reports.length} laporan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8CA096),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.isLoading && widget.reports.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF006C49)),
              ),
            )
          else if (widget.reports.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FBF9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC4E8D3), width: 1.5),
              ),
              child: Text(
                'Belum ada catatan sekarang.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8CA096),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: widget.maxListHeight),
              child: Scrollbar(
                controller: _scrollController,
                child: ListView.separated(
                  controller: _scrollController,
                  shrinkWrap: true,
                  primary: false,
                  itemCount: widget.reports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final report = widget.reports[index];
                    final isMine =
                        report.isMine || widget.myReportIds.contains(report.id);
                    final canManage = widget.isStaff || isMine;
                    final relativeTime = _formatRelativeTime(report.createdAt);
                    final locationNote = report.locationNote.trim();
                    final description = report.description.trim();

                    return Material(
                      color: const Color(0xFFF8FBF9),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        hoverColor: const Color(0xFFF0F6F2),
                        onTap: widget.onSelectReport == null
                            ? null
                            : () => widget.onSelectReport!(report),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2EDE6)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: report.isResolved
                                      ? const Color(0xFFDCF3E4)
                                      : const Color(0xFFFDE8E8),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  report.isResolved
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.location_on_outlined,
                                  size: 18,
                                  color: report.isResolved
                                      ? const Color(0xFF0C4A35)
                                      : const Color(0xFFDC2626),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: report.isResolved
                                                ? const Color(0xFFDCF3E4)
                                                : const Color(0xFFFDE8E8),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            report.isResolved
                                                ? 'Selesai'
                                                : 'Belum Selesai',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: report.isResolved
                                                  ? const Color(0xFF0E8A47)
                                                  : const Color(0xFFDC3D43),
                                            ),
                                          ),
                                        ),
                                        if (isMine)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE7F0FE),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              'Laporan Saya',
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(
                                                      0xFF1D4ED8,
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        Text(
                                          relativeTime,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF8CA096),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      report.title,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.1,
                                        color: const Color(0xFF16241F),
                                      ),
                                    ),
                                    if (description.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.5,
                                          height: 1.35,
                                          color: const Color(0xFF4B5E55),
                                        ),
                                      ),
                                    ],
                                    if (locationNote.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 12,
                                            color: Color(0xFF64766D),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              locationNote,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                    fontSize: 11.5,
                                                    color: const Color(
                                                      0xFF64766D,
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (report.hasPhoto) ...[
                                      const SizedBox(height: 8),
                                      ReportPhotoPreview(
                                        reportId: report.id,
                                        api: widget.api,
                                        height: 130,
                                        borderRadius: 10,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (canManage) ...[
                                const SizedBox(width: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (!report.isResolved &&
                                        widget.onResolveReport != null)
                                      IconButton(
                                        tooltip: 'Tandai Selesai',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(
                                          minWidth: 30,
                                          minHeight: 30,
                                        ),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: Color(0xFF0C4A35),
                                        ),
                                        onPressed: () =>
                                            widget.onResolveReport!(report),
                                      ),
                                    if (widget.onDeleteReport != null)
                                      IconButton(
                                        tooltip: 'Hapus laporan',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(
                                          minWidth: 30,
                                          minHeight: 30,
                                        ),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 16,
                                          color: Color(0xFFE5484D),
                                        ),
                                        onPressed: () =>
                                            widget.onDeleteReport!(report),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
