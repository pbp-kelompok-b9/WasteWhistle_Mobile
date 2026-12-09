import 'dart:typed_data';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wastewhistle_mobile/services/report_api_client.dart';

class ReportPhotoPreview extends StatefulWidget {
  const ReportPhotoPreview({
    super.key,
    required this.reportId,
    this.api,
    this.height = 160,
    this.borderRadius = 12,
    this.onTap,
  });

  final int reportId;
  final ReportApiClient? api;
  final double height;
  final double borderRadius;
  final VoidCallback? onTap;

  static final Map<int, Uint8List> _cache = {};

  static void evict(int reportId) => _cache.remove(reportId);

  @override
  State<ReportPhotoPreview> createState() => _ReportPhotoPreviewState();
}

class _ReportPhotoPreviewState extends State<ReportPhotoPreview> {
  late Future<Uint8List> _photoFuture;

  ReportApiClient get _client => widget.api ?? ReportApiClient.shared;

  @override
  void initState() {
    super.initState();
    _photoFuture = _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant ReportPhotoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reportId != widget.reportId || oldWidget.api != widget.api) {
      _photoFuture = _loadPhoto();
    }
  }

  Future<Uint8List> _loadPhoto() async {
    final cached = ReportPhotoPreview._cache[widget.reportId];
    if (cached != null) return cached;
    final bytes = await _client.getReportPhoto(widget.reportId);
    ReportPhotoPreview._cache[widget.reportId] = bytes;
    return bytes;
  }

  Widget _buildFallback() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBF9),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: const Color(0xFFE2EDE6)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.image_not_supported_outlined,
            size: 16,
            color: Color(0xFF8CA096),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Foto tidak dapat dimuat',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF8CA096),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _photoFuture,
      builder: (context, snap) {
        if (snap.hasError) {
          return _buildFallback();
        }
        if (!snap.hasData) {
          return Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FBF9),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: const Color(0xFFE2EDE6)),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF006C49),
                ),
              ),
            ),
          );
        }

        final image = ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Image.memory(
            snap.requireData,
            width: double.infinity,
            height: widget.height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildFallback(),
          ),
        );

        if (widget.onTap == null) return image;

        return GestureDetector(
          onTap: widget.onTap,
          child: Stack(
            children: [
              image,
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB3101F19),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.zoom_in_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Perbesar',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
