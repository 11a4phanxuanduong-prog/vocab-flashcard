import 'word.dart';

enum QuizMode {
  chooseMeaning,
  chooseWord,
  typeWord,
  typeByAudio,
  matching;

  String get label {
    switch (this) {
      case QuizMode.chooseMeaning:
        return 'Chọn nghĩa đúng';
      case QuizMode.chooseWord:
        return 'Chọn từ đúng';
      case QuizMode.typeWord:
        return 'Điền từ theo nghĩa';
      case QuizMode.typeByAudio:
        return 'Điền từ theo phát âm';
      case QuizMode.matching:
        return 'Ghép cặp từ và nghĩa';
    }
  }

  String get labelEn {
    switch (this) {
      case QuizMode.chooseMeaning:
        return 'Choose the meaning';
      case QuizMode.chooseWord:
        return 'Choose the word';
      case QuizMode.typeWord:
        return 'Fill in the word';
      case QuizMode.typeByAudio:
        return 'Listening';
      case QuizMode.matching:
        return 'Matching';
    }
  }

  bool get isTyping => this == QuizMode.typeWord || this == QuizMode.typeByAudio;
}

class QuizQuestion {
  const QuizQuestion({
    required this.word,
    required this.mode,
    required this.prompt,
    required this.correct,
    this.options = const [],
    this.pairs = const [],
    this.alsoCorrect = const {},
  });

  final Word word;
  final QuizMode mode;

  /// Nội dung hiển thị làm câu hỏi (rỗng với dạng nghe phát âm).
  final String prompt;
  final String correct;
  final List<String> options;

  /// Dạng ghép cặp: các từ cần ghép với nghĩa của chúng.
  final List<Word> pairs;

  /// Các từ khác cùng nghĩa với đề bài, trả lời bằng từ nào cũng được tính đúng.
  final Set<String> alsoCorrect;
}

class QuizAnswerRecord {
  const QuizAnswerRecord({
    required this.question,
    required this.given,
    required this.isCorrect,
  });

  final QuizQuestion question;
  final String given;
  final bool isCorrect;
}

/// Kết quả một lần làm bài (lưu lịch sử).
class QuizResult {
  const QuizResult({
    this.id,
    this.deckId,
    required this.deckName,
    required this.mode,
    required this.total,
    required this.correct,
    required this.takenAt,
  });

  final int? id;
  final int? deckId;
  final String deckName;
  final QuizMode mode;
  final int total;
  final int correct;
  final DateTime takenAt;

  double get percent => total == 0 ? 0 : correct * 100 / total;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'deck_id': deckId,
        'deck_name': deckName,
        'mode': mode.name,
        'total': total,
        'correct': correct,
        'taken_at': takenAt.millisecondsSinceEpoch,
      };

  factory QuizResult.fromMap(Map<String, Object?> m) => QuizResult(
        id: m['id'] as int?,
        deckId: m['deck_id'] as int?,
        deckName: (m['deck_name'] as String?) ?? '',
        mode: QuizMode.values.firstWhere(
          (e) => e.name == m['mode'],
          orElse: () => QuizMode.chooseMeaning,
        ),
        total: (m['total'] as int?) ?? 0,
        correct: (m['correct'] as int?) ?? 0,
        takenAt: DateTime.fromMillisecondsSinceEpoch(m['taken_at'] as int),
      );
}
