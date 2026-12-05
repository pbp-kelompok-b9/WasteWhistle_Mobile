import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/services.dart';

const _gallery = MethodChannel('wastewhistle/reporting/photo');

Future<Uint8List?> pickReportPhoto() async {
  final input = await _gallery.invokeMethod<Uint8List>('pick');
  if (input == null) return null;
  final buffer = await ui.ImmutableBuffer.fromUint8List(input);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      if (descriptor.width * descriptor.height > 65000000) {
        throw const FormatException('Resolusi foto terlalu besar.');
      }
      // PNG from an 8-bit RGBA raster at 580 x 580 fits the API limit, even for noise.
      var maxSide = 1200;
      while (true) {
        final ratio = math.min(
          1.0,
          maxSide / math.max(descriptor.width, descriptor.height),
        );
        final codec = await descriptor.instantiateCodec(
          targetWidth: math.max(1, (descriptor.width * ratio).round()),
          targetHeight: math.max(1, (descriptor.height * ratio).round()),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final png = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (png != null && png.lengthInBytes <= 1536 * 1024) {
              return png.buffer.asUint8List(
                png.offsetInBytes,
                png.lengthInBytes,
              );
            }
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
        if (maxSide == 580) {
          throw const FormatException('Foto tidak dapat diproses.');
        }
        maxSide = 580;
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}
