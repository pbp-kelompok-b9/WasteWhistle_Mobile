import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../screens/report_waste.dart';

class WasteMapSection extends StatefulWidget {
  final List<MapIncidentReport> reports;
  final List<MapWasteBankItem> wasteBanks;
  final Set<String> myReportIds;
  final bool isStaff;
  final bool isLoading;
  final VoidCallback? onReportCreated;
  final ValueChanged<MapIncidentReport>? onResolveReport;
  final ValueChanged<MapIncidentReport>? onDeleteReport;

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

  String _searchQuery = '';
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);

  List<MapIncidentReport> get _filteredReports {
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
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void fitMapToReports() {
    final points = widget.reports
        .where((r) => r.hasValidCoordinates)
        .map((r) => LatLng(r.latitude!, r.longitude!))
        .toList();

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

  void focusReportOnMap(MapIncidentReport report) {
    if (!report.hasValidCoordinates) return;

    setState(() {
      if (report.isResolved && !_showResolved) {
        _showResolved = true;
      } else if (!report.isResolved && !_showUnresolved) {
        _showUnresolved = true;
      }
    });

    _mapController.move(LatLng(report.latitude!, report.longitude!), 17.0);
    _showReportPopupSheet(report);
  }

  List<Marker> _buildMapMarkers() {
    final markers = <Marker>[];

    for (final report in _filteredReports) {
      if (!report.hasValidCoordinates) continue;
      if (report.isResolved && !_showResolved) continue;
      if (!report.isResolved && !_showUnresolved) continue;

      markers.add(
        Marker(
          point: LatLng(report.latitude!, report.longitude!),
          width: 32,
          height: 44,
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
        if (!bank.hasValidCoordinates) continue;
        markers.add(
          Marker(
            point: LatLng(bank.latitude!, bank.longitude!),
            width: 34,
            height: 46,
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
                        userAgentPackageName: 'com.wastewhistle.app',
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
                            final nextZoom =
                                (_mapController.camera.zoom + 1).clamp(5.0, 20.0);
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
                            final nextZoom =
                                (_mapController.camera.zoom - 1).clamp(5.0, 20.0);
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
                          _buildMapControlButton(
                            Icons.my_location_rounded,
                            fitMapToReports,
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

  void _showReportPopupSheet(MapIncidentReport report) {
    final canManage =
        widget.isStaff || widget.myReportIds.contains(report.id.toString());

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
                    if (report.formattedDate.isNotEmpty)
                      Text(
                        '📅 ${report.formattedDate}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFF64766D),
                        ),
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
                  Text(
                    '📍 Patokan: ${report.locationNote}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF64766D),
                    ),
                  ),
                ],
                if (report.hasValidCoordinates) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFE2EDE6)),
                  const SizedBox(height: 8),
                  Text(
                    'Koordinat: ${report.latitude!.toStringAsFixed(5)}, ${report.longitude!.toStringAsFixed(5)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF115D3F),
                    ),
                  ),
                ],
                if (!report.isResolved &&
                    canManage &&
                    widget.onResolveReport != null) ...[
                  const SizedBox(height: 14),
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

  void _showWasteBankPopupSheet(MapWasteBankItem bank) {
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
                Text(
                  '📍 ${bank.address.isNotEmpty ? bank.address : '-'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: const Color(0xFF6D8076),
                  ),
                ),
                if (bank.contactNumber.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '📞 ${bank.contactNumber}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: const Color(0xFF6D8076),
                    ),
                  ),
                ],
                if (bank.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '✉️ ${bank.email}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: const Color(0xFF6D8076),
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
}

enum _MapPinType { unresolved, resolved, wasteBank }

class _MapPinIcon extends StatelessWidget {
  final _MapPinType type;

  const _MapPinIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    final Color pinColor;
    final IconData? innerIcon;

    switch (type) {
      case _MapPinType.unresolved:
        pinColor = const Color(0xFFDC2626);
        innerIcon = null;
        break;
      case _MapPinType.resolved:
        pinColor = const Color(0xFF16A34A);
        innerIcon = Icons.check_rounded;
        break;
      case _MapPinType.wasteBank:
        pinColor = const Color(0xFF2563EB);
        innerIcon = Icons.account_balance_rounded;
        break;
    }

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(
          Icons.location_on_rounded,
          size: 42,
          color: pinColor,
          shadows: const [
            Shadow(
              color: Color(0x40000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        Positioned(
          top: 9,
          child: Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: innerIcon != null
                ? Icon(innerIcon, size: 10, color: pinColor)
                : null,
          ),
        ),
      ],
    );
  }
}

class MapIncidentReport {
  final dynamic id;
  final String reporterUsername;
  final String title;
  final String description;
  final String locationNote;
  final double? latitude;
  final double? longitude;
  final bool isResolved;
  final String formattedDate;

  const MapIncidentReport({
    required this.id,
    required this.reporterUsername,
    required this.title,
    required this.description,
    required this.locationNote,
    this.latitude,
    this.longitude,
    required this.isResolved,
    required this.formattedDate,
  });

  bool get hasValidCoordinates => latitude != null && longitude != null;
}

class MapWasteBankItem {
  final dynamic id;
  final String name;
  final String address;
  final String contactNumber;
  final String email;
  final double? latitude;
  final double? longitude;

  const MapWasteBankItem({
    required this.id,
    required this.name,
    required this.address,
    required this.contactNumber,
    required this.email,
    this.latitude,
    this.longitude,
  });

  bool get hasValidCoordinates => latitude != null && longitude != null;
}
