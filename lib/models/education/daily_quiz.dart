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

class DailyQuizAnswer {
  const DailyQuizAnswer({
    required this.chosen,
    required this.correct,
    required this.correctBin,
  });

  final String chosen;
  final bool correct;
  final String correctBin;

  factory DailyQuizAnswer.fromJson(Map<String, dynamic> json) =>
      DailyQuizAnswer(
        chosen: json['chosen'] as String? ?? '',
        correct: json['correct'] == true,
        correctBin: json['correct_bin'] as String? ?? '',
      );
}

class DailyQuiz {
  const DailyQuiz({
    required this.status,
    this.total = 0,
    this.score,
    this.questions = const [],
    this.answeredIds = const {},
    this.answers = const {},
  });
  final String status;
  final int total;
  final int? score;
  final List<DailyQuizQuestion> questions;
  final Set<String> answeredIds;
  final Map<String, DailyQuizAnswer> answers;

  factory DailyQuiz.fromJson(Map<String, dynamic> json) {
    final rawAnswers = (json['answers'] as Map<String, dynamic>?) ?? const {};
    final parsedAnswers = <String, DailyQuizAnswer>{};
    for (final entry in rawAnswers.entries) {
      if (entry.value is Map<String, dynamic>) {
        parsedAnswers[entry.key] = DailyQuizAnswer.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    return DailyQuiz(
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
          .map(
            (item) => DailyQuizQuestion.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      answeredIds: rawAnswers.keys.toSet(),
      answers: parsedAnswers,
    );
  }
}
