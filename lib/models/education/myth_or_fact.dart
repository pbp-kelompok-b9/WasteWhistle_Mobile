class MythOrFact {
  const MythOrFact({
    this.id,
    required this.statement,
    required this.isMyth,
    required this.explanation,
    this.sourceUrl = '',
  });
  final String? id;
  final String statement;
  final bool isMyth;
  final String explanation;
  final String sourceUrl;

  factory MythOrFact.fromJson(Map<String, dynamic> json) => MythOrFact(
    id: json['id']?.toString(),
    statement: json['statement'] as String? ?? '',
    isMyth: json['is_myth'] as bool? ?? false,
    explanation: json['explanation'] as String? ?? '',
    sourceUrl: json['source_url'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'statement': statement,
    'is_myth': isMyth,
    'explanation': explanation,
    'source_url': sourceUrl,
  };
}
