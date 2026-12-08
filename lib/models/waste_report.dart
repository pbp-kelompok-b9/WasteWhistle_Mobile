import 'dart:math';

class WasteReport {
  const WasteReport({
    required this.id,
    required this.title,
    required this.description,
    required this.locationNote,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.isResolved,
    required this.isMine,
    required this.hasPhoto,
  });

  final int id;
  final String title;
  final String description;
  final String locationNote;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final bool isResolved;
  final bool isMine;
  final bool hasPhoto;

  factory WasteReport.fromJson(Map<String, dynamic> json) {
    return WasteReport(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      locationNote: json['location_note'] as String? ?? '',
      latitude: double.parse(json['latitude'].toString()),
      longitude: double.parse(json['longitude'].toString()),
      createdAt: DateTime.parse(json['created_at'] as String),
      isResolved: json['is_resolved'] == true,
      isMine: json['is_mine'] == true,
      hasPhoto: json['has_photo'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'location_note': locationNote,
      'latitude': latitude.toStringAsFixed(6),
      'longitude': longitude.toStringAsFixed(6),
    };
  }

  String get dateLabel {
    final date = createdAt.toUtc().add(const Duration(hours: 7));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} · ${two(date.hour)}:${two(date.minute)} WIB';
  }
}

String newSubmissionId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = 64 | (bytes[6] & 15);
  bytes[8] = 128 | (bytes[8] & 63);
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
