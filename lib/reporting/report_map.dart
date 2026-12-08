import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

typedef LocationChanged = void Function(double latitude, double longitude);

/// Slippy-map coordinates in Web Mercator. The longitude wraps at the dateline.
Offset _project(double lat, double lon, int zoom) {
  final scale = (256 << zoom).toDouble();
  final rad = lat.clamp(-85.05112878, 85.05112878) * math.pi / 180;
  return Offset(
    (lon + 180) / 360 * scale,
    (1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2 * scale,
  );
}

class ReportMap extends StatefulWidget {
  const ReportMap({super.key, this.lat, this.lon, required this.onPick});
  final double? lat, lon;
  final LocationChanged onPick;
  @override
  State<ReportMap> createState() => _ReportMapState();
}

class _ReportMapState extends State<ReportMap> {
  int zoom = 14;
  late Offset center;
  Offset? lastFocus;
  double lastScale = 1;
  @override
  void initState() {
    super.initState();
    center = _project(widget.lat ?? -6.2088, widget.lon ?? 106.8456, zoom);
  }

  @override
  void didUpdateWidget(ReportMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lat != null &&
        widget.lon != null &&
        (widget.lat != oldWidget.lat || widget.lon != oldWidget.lon)) {
      center = _project(widget.lat!, widget.lon!, zoom);
    }
  }

  void zoomBy(int by, [Offset anchor = Offset.zero]) {
    final next = (zoom + by).clamp(2, 18);
    final factor = math.pow(2, next - zoom).toDouble();
    center = (center + anchor) * factor - anchor;
    zoom = next;
  }

  void constrain() {
    final size = (256 << zoom).toDouble();
    center = Offset(center.dx % size, center.dy.clamp(0, size));
  }

  void pick(Offset world) {
    final size = (256 << zoom).toDouble();
    final n = math.pi * (1 - 2 * (world.dy / size).clamp(0.0, 1.0));
    widget.onPick(
      math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi,
      (world.dx % size) / size * 360 - 180,
    );
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      height: 210,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final mid = Offset(bounds.maxWidth / 2, bounds.maxHeight / 2);
          final origin = center - mid;
          final count = 1 << zoom;
          final tiles = <Widget>[];
          for (
            int x = (origin.dx / 256).floor();
            x <= ((origin.dx + bounds.maxWidth) / 256).floor();
            x++
          ) {
            for (
              int y = (origin.dy / 256).floor();
              y <= ((origin.dy + bounds.maxHeight) / 256).floor();
              y++
            ) {
              if (y < 0 || y >= count) continue;
              tiles.add(
                Positioned(
                  left: x * 256 - origin.dx,
                  top: y * 256 - origin.dy,
                  width: 256,
                  height: 256,
                  child: Image.network(
                    'https://tile.openstreetmap.org/$zoom/${x % count}/$y.png',
                    headers: const {
                      'User-Agent': 'WasteWhistleMobile/1.0 (pbp-kelompok-b9)',
                    },
                    excludeFromSemantics: true,
                    errorBuilder: (_, error, stack) => ColoredBox(
                      color: const Color(0xffe4ede9),
                      child:
                          x == (center.dx / 256).floor() &&
                              y == (center.dy / 256).floor()
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: Text(
                                  'Peta belum termuat. Koordinat dapat diisi manual.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              );
            }
          }
          final pin = widget.lat == null || widget.lon == null
              ? null
              : _project(widget.lat!, widget.lon!, zoom) - origin;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (e) => pick(origin + e.localPosition),
                  onScaleStart: (e) {
                    lastFocus = e.localFocalPoint;
                    lastScale = 1;
                  },
                  onScaleUpdate: (e) => setState(() {
                    center -=
                        e.localFocalPoint - (lastFocus ?? e.localFocalPoint);
                    lastFocus = e.localFocalPoint;
                    final ratio = e.scale / lastScale;
                    if (ratio >= 1.65 || ratio <= 0.60) {
                      zoomBy(ratio > 1 ? 1 : -1, e.localFocalPoint - mid);
                      lastScale = e.scale;
                    }
                    constrain();
                  }),
                  child: ColoredBox(
                    color: const Color(0xffe4ede9),
                    child: Stack(
                      children: [
                        ...tiles,
                        if (pin != null)
                          Positioned(
                            left: pin.dx - 17,
                            top: pin.dy - 34,
                            child: const Icon(
                              Icons.location_on,
                              color: Color(0xffbd352d),
                              size: 34,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    children: [
                      IconButton(
                        tooltip: 'Perbesar',
                        icon: const Icon(Icons.add),
                        onPressed: () => setState(() {
                          zoomBy(1);
                          constrain();
                        }),
                      ),
                      IconButton(
                        tooltip: 'Perkecil',
                        icon: const Icon(Icons.remove),
                        onPressed: () => setState(() {
                          zoomBy(-1);
                          constrain();
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 4,
                bottom: 4,
                child: ColoredBox(
                  color: Colors.white,
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 2,
                child: ActionChip(
                  label: const Text('Pilih titik tengah'),
                  onPressed: () => pick(center),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
