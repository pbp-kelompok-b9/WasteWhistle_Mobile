import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import 'package:wastewhistle_mobile/models/waste_bank.dart';
import 'package:wastewhistle_mobile/models/waste_report.dart';
import 'package:wastewhistle_mobile/screens/report_waste.dart';
import 'package:wastewhistle_mobile/services/report_api_client.dart';

class WasteMapSection extends StatefulWidget {
  final List<WasteReport> reports;
  final List<WasteBank> wasteBanks;
  final Set<int> myReportIds;
  final bool isStaff;
  final bool isLoading;
  final VoidCallback? onReportCreated;
  final ValueChanged<WasteReport>? onResolveReport;
  final ValueChanged<WasteReport>? onDeleteReport;

  const WasteMapSection({
    super.key,
    this.reports = const [],
    this.wasteBanks = const [],
    this.myReportIds = const {},
    this.isStaff = false,
    this.isLoading = false,
    this.onReportCreated,
    this.onResolveReport,
    this.onDeleteReport,
  });

  @override
  State<WasteMapSection> createState() => WasteMapSectionState();
}

class WasteMapSectionState extends State<WasteMapSection> {
  bool _showUnresolved = true;
  bool _showResolved = true;
  bool _showWasteBanks = true;
  bool _hasAutoFitted = false;

  LatLng? _currentLocation;
  bool _locating = false;

  String _searchQuery = '';
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  bool _hasValidReportCoords(WasteReport report) {
    return report.latitude.isFinite &&
        report.longitude.isFinite &&
        report.latitude.abs() <= 90 &&
        report.longitude.abs() <= 180;
  }

  bool _hasValidBankCoords(WasteBank bank) {
    return bank.latitude.isFinite &&
        bank.longitude.isFinite &&
        bank.latitude.abs() <= 90 &&
        bank.longitude.abs() <= 180;
  }

  List<WasteReport> get _filteredReports {
    if (_searchQuery.isEmpty) return widget.reports;
    return widget.reports.where((r) {
      return r.title.toLowerCase().contains(_searchQuery) ||
          r.locationNote.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase().trim();
      });
    });
  }

  @override
  void didUpdateWidget(covariant WasteMapSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasMarkers =
        widget.reports.isNotEmpty || widget.wasteBanks.isNotEmpty;
    if (!_hasAutoFitted && hasMarkers) {
      _hasAutoFitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) fitMapToMarkers();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _goToCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showLocationSnack('Aktifkan layanan lokasi (GPS) perangkat Anda.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationSnack('Izin lokasi ditolak.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;

      final point = LatLng(position.latitude, position.longitude);
      setState(() => _currentLocation = point);
      _mapController.move(point, 16.5);
    } catch (_) {
      _showLocationSnack('Gagal mendapatkan lokasi saat ini.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showLocationSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontSize: 12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void fitMapToMarkers() {
    final points = <LatLng>[
      for (final r in widget.reports)
        if (_hasValidReportCoords(r)) LatLng(r.latitude, r.longitude),
      for (final b in widget.wasteBanks)
        if (_hasValidBankCoords(b)) LatLng(b.latitude, b.longitude),
    ];

    if (points.isEmpty) {
      _mapController.move(_defaultCenter, 13.0);
      return;
    }

    if (points.length == 1) {
      _mapController.move(points.first, 15.0);
    } else {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(40),
        ),
      );
    }
  }

  void focusReportOnMap(WasteReport report) {
    if (!_hasValidReportCoords(report)) return;

    setState(() {
      if (report.isResolved && !_showResolved) {
        _showResolved = true;
      } else if (!report.isResolved && !_showUnresolved) {
        _showUnresolved = true;
      }
    });

    _mapController.move(LatLng(report.latitude, report.longitude), 17.0);
    _showReportPopupSheet(report);
  }

  List<Marker> _buildMapMarkers() {
    final markers = <Marker>[];

    if (_currentLocation != null) {
      markers.add(
        Marker(
          point: _currentLocation!,
          width: 22,
          height: 22,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2563EB),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x332563EB),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ),
      );
    }

    for (final report in _filteredReports) {
      if (!_hasValidReportCoords(report)) continue;
      if (report.isResolved && !_showResolved) continue;
      if (!report.isResolved && !_showUnresolved) continue;

      markers.add(
        Marker(
          point: LatLng(report.latitude, report.longitude),
          width: 25,
          height: 41,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => _showReportPopupSheet(report),
            child: _MapPinIcon(
              type: report.isResolved
                  ? _MapPinType.resolved
                  : _MapPinType.unresolved,
            ),
          ),
        ),
      );
    }

    if (_showWasteBanks) {
      for (final bank in widget.wasteBanks) {
        if (!_hasValidBankCoords(bank)) continue;
        markers.add(
          Marker(
            point: LatLng(bank.latitude, bank.longitude),
            width: 28,
            height: 42,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () => _showWasteBankPopupSheet(bank),
              child: const _MapPinIcon(type: _MapPinType.wasteBank),
            ),
          ),
        );
      }
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0x0A002115),
          width: 0.8,
        ),
        color: Colors.white,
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
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE2EDE6)),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF8CA096),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: const Color(0xFF101F19),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText:
                          'Cari laporan berdasarkan judul atau patokan lokasi…',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: const Color(0xFF8CA096),
                      ),
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () => _searchController.clear(),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFF8CA096),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'FILTER',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  color: const Color(0xFF8CA096),
                ),
              ),
              _buildFilterChip(
                label: 'Belum Selesai',
                dotColor: const Color(0xFFDC2626),
                isSelected: _showUnresolved,
                onTap: () => setState(() => _showUnresolved = !_showUnresolved),
              ),
              _buildFilterChip(
                label: 'Selesai',
                dotColor: const Color(0xFF16A34A),
                isSelected: _showResolved,
                onTap: () => setState(() => _showResolved = !_showResolved),
              ),
              _buildFilterChip(
                label: 'Bank Sampah',
                dotColor: const Color(0xFF2563EB),
                isSelected: _showWasteBanks,
                onTap: () => setState(() => _showWasteBanks = !_showWasteBanks),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 340,
              decoration: BoxDecoration(
                color: const Color(0xFFEAEDFF),
                border: Border.all(
                  color: const Color(0xFFE2EDE6),
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: const MapOptions(
                      initialCenter: _defaultCenter,
                      initialZoom: 13.0,
                      minZoom: 5.0,
                      maxZoom: 20.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.wastewhistle.mobile',
                      ),
                      MarkerLayer(markers: _buildMapMarkers()),
                    ],
                  ),
                  if (widget.isLoading)
                    const Positioned(
                      top: 12,
                      right: 12,
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF006C49),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMapControlButton(Icons.add_rounded, () {
                            final nextZoom = (_mapController.camera.zoom + 1)
                                .clamp(5.0, 20.0);
                            _mapController.move(
                              _mapController.camera.center,
                              nextZoom,
                            );
                          }),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF0F4F2),
                          ),
                          _buildMapControlButton(Icons.remove_rounded, () {
                            final nextZoom = (_mapController.camera.zoom - 1)
                                .clamp(5.0, 20.0);
                            _mapController.move(
                              _mapController.camera.center,
                              nextZoom,
                            );
                          }),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF0F4F2),
                          ),
                          if (_locating)
                            const SizedBox(
                              width: 34,
                              height: 34,
                              child: Padding(
                                padding: EdgeInsets.all(9),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF006C49),
                                ),
                              ),
                            )
                          else
                            _buildMapControlButton(
                              Icons.my_location_rounded,
                              _goToCurrentLocation,
                            ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF0F4F2),
                          ),
                          _buildMapControlButton(
                            Icons.zoom_out_map_rounded,
                            fitMapToMarkers,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: Center(
                      child: Material(
                        color: const Color(0xFF15382B),
                        borderRadius: BorderRadius.circular(999),
                        elevation: 3,
                        shadowColor: const Color(0x33101F19),
                        child: InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ReportWastePage(),
                              ),
                            );
                            widget.onReportCreated?.call();
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                            child: Text(
                              'Laporkan Titik Sampah',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                letterSpacing: -0.1,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required Color dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFDCF3E4) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFB6E7C9)
                : const Color(0xFFE2EDE6),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: const Color(0xFF101F19),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapControlButton(
    IconData icon,
    VoidCallback onTap, {
    Color iconColor = const Color(0xFF101F19),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }

  void _showReportPhotoDialog(WasteReport report) {
    final photoFuture = ReportApiClient.shared.getReportPhoto(report.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          report.title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: const Color(0xFF101F19),
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 340),
          child: FutureBuilder(
            future: photoFuture,
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  snap.error.toString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: const Color(0xFFDC2626),
                  ),
                );
              }
              if (!snap.hasData) {
                return const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFF006C49)),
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
                color: const Color(0xFF006C49),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReportPopupSheet(WasteReport report) {
    final canManage = widget.isStaff ||
        report.isMine ||
        widget.myReportIds.contains(report.id);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2EDE6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: report.isResolved
                            ? const Color(0xFFDCF3E4)
                            : const Color(0xFFFDE8E8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        report.isResolved ? 'SELESAI' : 'BELUM SELESAI',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: report.isResolved
                              ? const Color(0xFF0E8A47)
                              : const Color(0xFFDC3D43),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: Color(0xFF64766D),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          report.dateLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: const Color(0xFF64766D),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  report.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF11352B),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  report.description.isNotEmpty
                      ? report.description
                      : 'Tidak ada deskripsi.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.4,
                    color: const Color(0xFF1A202C),
                  ),
                ),
                if (report.locationNote.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.signpost_outlined,
                        size: 14,
                        color: Color(0xFF64766D),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Patokan: ${report.locationNote}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: const Color(0xFF64766D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_hasValidReportCoords(report)) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFE2EDE6)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Color(0xFF115D3F),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF115D3F),
                        ),
                      ),
                    ],
                  ),
                ],
                if (report.hasPhoto) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showReportPhotoDialog(report);
                    },
                    icon: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('Lihat Foto'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0C4A35),
                      side: const BorderSide(color: Color(0xFFE2EDE6)),
                      shape: const StadiumBorder(),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                if (!report.isResolved &&
                    canManage &&
                    widget.onResolveReport != null) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onResolveReport!(report);
                    },
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Tandai Selesai'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDCF3E4),
                      foregroundColor: const Color(0xFF0C4A35),
                      elevation: 0,
                      shape: const StadiumBorder(),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
                if (canManage && widget.onDeleteReport != null) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onDeleteReport!(report);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('Hapus Laporan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFDECEC),
                      foregroundColor: const Color(0xFFDC2626),
                      elevation: 0,
                      shape: const StadiumBorder(),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWasteBankPopupSheet(WasteBank bank) {
    final contactNumber = bank.contactNumber;
    final email = bank.email;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2EDE6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F0FE),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'BANK SAMPAH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  bank.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF10251D),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Color(0xFF6D8076),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        bank.address.isNotEmpty ? bank.address : '-',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: const Color(0xFF6D8076),
                        ),
                      ),
                    ),
                  ],
                ),
                if (contactNumber != null && contactNumber.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 14,
                        color: Color(0xFF6D8076),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        contactNumber,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: const Color(0xFF6D8076),
                        ),
                      ),
                    ],
                  ),
                ],
                if (email != null && email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.mail_outline_rounded,
                        size: 14,
                        color: Color(0xFF6D8076),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        email,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: const Color(0xFF6D8076),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _MapPinType { unresolved, resolved, wasteBank }

class _MapPinIcon extends StatelessWidget {
  final _MapPinType type;

  const _MapPinIcon({required this.type});

  static const _unresolvedPinSvg = '''
<svg width="25" height="41" viewBox="0 0 24 36" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 0C5.37 0 0 5.37 0 12c0 9 12 24 12 24s12-15 12-24c0-6.63-5.37-12-12-12z" fill="#DC2626"/>
  <circle cx="12" cy="11" r="4.5" fill="#FFFFFF"/>
</svg>
''';

  static const _resolvedPinSvg = '''
<svg width="25" height="41" viewBox="0 0 24 36" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 0C5.37 0 0 5.37 0 12c0 9 12 24 12 24s12-15 12-24c0-6.63-5.37-12-12-12z" fill="#16A34A"/>
  <circle cx="12" cy="11" r="5" fill="#FFFFFF"/>
  <path d="M9.8 11L11.2 12.4L14.2 9.4" stroke="#16A34A" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const _wasteBankPinSvg = '''
<svg width="28" height="42" viewBox="0 0 24 36" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 0C5.37 0 0 5.37 0 12c0 9 12 24 12 24s12-15 12-24c0-6.63-5.37-12-12-12z" fill="#2563EB"/>
  <circle cx="12" cy="11" r="7.5" fill="#FFFFFF"/>
  <path d="M12 6.5L6.5 9.5V10.5H17.5V9.5L12 6.5ZM8 11.5H9.5V14.5H8V11.5ZM11.25 11.5H12.75V14.5H11.25V11.5ZM14.5 11.5H16V14.5H14.5V11.5ZM6 15.5V16.5H18V15.5H6Z" fill="#2563EB"/>
</svg>
''';

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case _MapPinType.unresolved:
        return SvgPicture.string(_unresolvedPinSvg, width: 25, height: 41);
      case _MapPinType.resolved:
        return SvgPicture.string(_resolvedPinSvg, width: 25, height: 41);
      case _MapPinType.wasteBank:
        return SvgPicture.string(_wasteBankPinSvg, width: 28, height: 42);
    }
  }
}
