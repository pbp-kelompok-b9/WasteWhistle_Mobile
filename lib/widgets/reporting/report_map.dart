import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

typedef LocationChanged = void Function(double latitude, double longitude);

class ReportMap extends StatefulWidget {
  const ReportMap({
    super.key,
    this.lat,
    this.lon,
    required this.onPick,
    this.height,
  });

  final double? lat, lon;
  final LocationChanged onPick;
  final double? height;

  @override
  State<ReportMap> createState() => _ReportMapState();
}

class _ReportMapState extends State<ReportMap> {
  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456);
  late final MapController _mapController;

  LatLng? _currentLocation;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void didUpdateWidget(ReportMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lat != null &&
        widget.lon != null &&
        (widget.lat != oldWidget.lat || widget.lon != oldWidget.lon)) {
      _mapController.move(
        LatLng(widget.lat!, widget.lon!),
        _mapController.camera.zoom,
      );
    }
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(3.0, 19.0);
    _mapController.move(camera.center, nextZoom);
  }

  void _pickCenter() {
    final center = _mapController.camera.center;
    widget.onPick(center.latitude, center.longitude);
  }

  Future<void> _goToCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showLocationMessage('Aktifkan layanan lokasi (GPS) perangkat Anda.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationMessage('Izin lokasi ditolak.');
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
      _mapController.move(point, 17);
      widget.onPick(point.latitude, point.longitude);
    } catch (_) {
      _showLocationMessage('Gagal mendapatkan lokasi saat ini.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showLocationMessage(String message) {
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

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = widget.lat != null && widget.lon != null;
    final initialCenter =
        hasPin ? LatLng(widget.lat!, widget.lon!) : _defaultCenter;

    final mapContent = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE4EDE9),
          border: Border.all(color: const Color(0xFFE2EDE6)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 15,
                minZoom: 3,
                maxZoom: 19,
                onTap: (_, point) =>
                    widget.onPick(point.latitude, point.longitude),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.wastewhistle.mobile',
                ),
                MarkerLayer(
                  markers: [
                    if (_currentLocation != null)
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
                    if (hasPin)
                      Marker(
                        point: LatLng(widget.lat!, widget.lon!),
                        width: 42,
                        height: 42,
                        alignment: Alignment.topCenter,
                        child: const _WastePinMarker(),
                      ),
                  ],
                ),
              ],
            ),

            // Center crosshair to guide "Pilih titik tengah"
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF006C49).withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF006C49),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Top-left status pill
            Positioned(
              left: 10,
              top: 10,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFE2EDE6)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14002115),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasPin
                            ? Icons.check_circle_rounded
                            : Icons.touch_app_rounded,
                        size: 13,
                        color: hasPin
                            ? const Color(0xFF006C49)
                            : const Color(0xFF64766D),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        hasPin
                            ? 'Titik ditandai'
                            : 'Ketuk peta untuk menandai',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF101F19),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Top-right zoom & current-location controls
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2EDE6)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14002115),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MapControlButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Perbesar',
                      onTap: () => _zoomBy(1),
                    ),
                    Container(
                      height: 1,
                      width: 24,
                      color: const Color(0xFFE2EDE6),
                    ),
                    _MapControlButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Perkecil',
                      onTap: () => _zoomBy(-1),
                    ),
                    Container(
                      height: 1,
                      width: 24,
                      color: const Color(0xFFE2EDE6),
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
                      _MapControlButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Lokasi saat ini',
                        onTap: _goToCurrentLocation,
                      ),
                  ],
                ),
              ),
            ),

            // Bottom-left OpenStreetMap attribution
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '© OpenStreetMap',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64766D),
                  ),
                ),
              ),
            ),

            // Bottom-center "Pilih titik tengah" action pill
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Center(
                child: Material(
                  color: const Color(0xFF101F19),
                  borderRadius: BorderRadius.circular(999),
                  elevation: 2,
                  child: InkWell(
                    onTap: _pickCenter,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.center_focus_strong_rounded,
                            size: 14,
                            color: Color(0xFFADEDD2),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Pilih titik tengah',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.height != null) {
      return SizedBox(height: widget.height, child: mapContent);
    }

    return AspectRatio(
      aspectRatio: 1,
      child: mapContent,
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: const Color(0xFF101F19)),
        ),
      ),
    );
  }
}

class _WastePinMarker extends StatelessWidget {
  const _WastePinMarker();

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.location_on_rounded,
      color: Color(0xFFDC2626),
      size: 40,
      shadows: [
        Shadow(
          color: Color(0x40000000),
          blurRadius: 6,
          offset: Offset(0, 3),
        ),
      ],
    );
  }
}
