class DecompositionInfo {
  const DecompositionInfo({
    this.id,
    required this.materialName,
    required this.estimatedDays,
    this.formattedDuration = '',
    this.barPercent = 0,
    this.barLevel = 'short',
  });
  final String? id;
  final String materialName;
  final int estimatedDays;
  final String formattedDuration;
  final int barPercent;
  final String barLevel;

  factory DecompositionInfo.fromJson(Map<String, dynamic> json) =>
      DecompositionInfo(
        id: json['id']?.toString(),
        materialName: json['material_name'] as String? ?? '',
        estimatedDays: (json['estimated_days'] as num?)?.toInt() ?? 0,
        formattedDuration: json['formatted_duration'] as String? ?? '',
        barPercent: (json['bar_percent'] as num?)?.toInt() ?? 0,
        barLevel: json['bar_level'] as String? ?? 'short',
      );

  Map<String, dynamic> toJson() => {
    'material_name': materialName,
    'estimated_days': estimatedDays,
  };
}
