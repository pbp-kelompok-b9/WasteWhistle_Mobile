import 'package:material_ui/material_ui.dart';

import '../../config.dart';

class RewardsColors {
  const RewardsColors._();

  static const Color green900 = Color(0xFF064E3B);
  static const Color green700 = Color(0xFF047857);
  static const Color green300 = Color(0xFF86D9B4);
  static const Color mint = Color(0xFFE7F6EE);
  static const Color mintSoft = Color(0xFFF3FAF6);
  static const Color mintBorder = Color(0xFFD5E9DE);
  static const Color background = appBackgroundColor;
  static const Color ink = Color(0xFF10231B);
  static const Color muted = Color(0xFF5D6F66);
  static const Color border = Color(0xFFDCEAE2);
  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEE2E2);
}

String formatPoints(int value) {
  final raw = value.abs().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < raw.length; index++) {
    if (index > 0 && (raw.length - index) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(raw[index]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

String levelTitle(int level) {
  if (level >= 5) {
    return 'Pahlawan Sampah';
  }
  if (level == 4) {
    return 'Penjaga Lingkungan';
  }
  if (level == 3) {
    return 'Pemilah Bijak';
  }
  if (level == 2) {
    return 'Pemilah Muda';
  }
  return 'Pemula Peduli';
}

IconData rewardCategoryIcon(String kategori) {
  switch (kategori) {
    case 'transportasi':
      return Icons.directions_bus_outlined;
    case 'belanja':
      return Icons.shopping_bag_outlined;
    case 'lingkungan':
      return Icons.eco_outlined;
    case 'acara':
      return Icons.confirmation_number_outlined;
    default:
      return Icons.card_giftcard_outlined;
  }
}
