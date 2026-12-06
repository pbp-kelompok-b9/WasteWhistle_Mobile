class DailyQuizQuestion {
  const DailyQuizQuestion({required this.id, required this.itemName});
  final String id;
  final String itemName;

  factory DailyQuizQuestion.fromJson(Map<String, dynamic> json) =>
      DailyQuizQuestion(
        id: json['id'].toString(),
        itemName: json['item_name'] as String? ?? '',
      );
}

class DailyQuiz {
  const DailyQuiz({
    required this.status,
    this.total = 0,
    this.score,
    this.questions = const [],
    this.answeredIds = const {}
  });
  final String status;
  final int total;
  final int? score;
  final List<DailyQuizQuestion> questions;
  final Set<String> answeredIds;

  factory DailyQuiz.fromJson(Map<String, dynamic> json) => DailyQuiz(
    status: json['status'] as String? ?? 'not_started',
    total:
        (json['total'] as num?)?.toInt() ??
        ((json['attempt'] is Map<String, dynamic>)
            ? ((json['attempt']['total'] as num?)?.toInt() ?? 0)
            : 0),
    score: (json['attempt'] is Map<String, dynamic>)
        ? (json['attempt']['score'] as num?)?.toInt()
        : null,
    questions: (json['questions'] as List<dynamic>? ?? const [])
        .map((item) => DailyQuizQuestion.fromJson(item as Map<String, dynamic>))
        .toList(),
    answeredIds: ((json['answers'] as Map<String, dynamic>?) ?? const {}).keys.toSet(),
  );
}
