class WasteGuide {
  const WasteGuide({
    this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.handlingInstruction,
  });
  final String? id;
  final String name;
  final String category;
  final String description;
  final String handlingInstruction;

  factory WasteGuide.fromJson(Map<String, dynamic> json) => WasteGuide(
    id: json['id']?.toString(),
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? 'residu',
    description: json['description'] as String? ?? '',
    handlingInstruction: json['handling_instruction'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'description': description,
    'handling_instruction': handlingInstruction,
  };

  static const categories = <String, String>{
    'organik': 'Sampah Organik',
    'anorganik': 'Sampah Anorganik',
    'kertas': 'Sampah Kertas',
    'residu': 'Sampah Residu',
    'b3': 'Sampah B3',
  };
}
