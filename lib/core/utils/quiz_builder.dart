import 'dart:math';

import '../../data/models/quiz_models.dart';
import '../../data/models/word.dart';

/// Sinh câu hỏi quiz từ danh sách từ. Là hàm thuần nên dễ kiểm thử.
class QuizBuilder {
  QuizBuilder._();

  /// Số từ tối thiểu để tạo được 4 lựa chọn.
  static const int minWordsForChoices = 4;

  /// Số cặp trong một câu ghép cặp.
  static const int pairsPerRound = 4;

  static List<QuizQuestion> build({
    required List<Word> pool,
    required QuizMode mode,
    required int count,
    required Random random,
  }) {
    final shuffled = [...pool]..shuffle(random);

    if (mode == QuizMode.matching) {
      // Mỗi câu là một bảng 4 cặp từ - nghĩa; số câu bằng khoảng count / 5.
      final rounds = (count / 5).ceil().clamp(1, 10);
      final size = pool.length < pairsPerRound ? pool.length : pairsPerRound;
      return [
        for (var r = 0; r < rounds; r++)
          () {
            final chunk = [
              for (var i = 0; i < size; i++)
                shuffled[(r * size + i) % shuffled.length],
            ];
            return QuizQuestion(
              word: chunk.first,
              mode: mode,
              prompt: '',
              correct: chunk.map((w) => w.word).join(', '),
              pairs: chunk,
            );
          }(),
      ];
    }

    final picked = shuffled.take(count).toList();

    return picked.map((w) {
      switch (mode) {
        case QuizMode.chooseMeaning:
          return QuizQuestion(
            word: w,
            mode: mode,
            prompt: w.word,
            correct: w.meaning,
            options: _options(w, pool, (x) => x.meaning, random),
          );
        case QuizMode.chooseWord:
          return QuizQuestion(
            word: w,
            mode: mode,
            prompt: w.meaning,
            correct: w.word,
            options: _options(w, pool, (x) => x.word, random),
          );
        case QuizMode.typeWord:
          return QuizQuestion(
            word: w,
            mode: mode,
            prompt: w.meaning,
            correct: w.word,
          );
        case QuizMode.typeByAudio:
          return QuizQuestion(
            word: w,
            mode: mode,
            prompt: '',
            correct: w.word,
          );
        case QuizMode.matching:
          throw StateError('unreachable');
      }
    }).toList();
  }

  static List<String> _options(
    Word target,
    List<Word> pool,
    String Function(Word) pick,
    Random random,
  ) {
    final correct = pick(target);
    final others = pool
        .where((x) => x.id != target.id)
        .map(pick)
        .where((s) => _norm(s) != _norm(correct))
        .toSet()
        .toList()
      ..shuffle(random);
    return [correct, ...others.take(3)]..shuffle(random);
  }

  static bool isCorrect(QuizQuestion q, String given) =>
      _norm(given) == _norm(q.correct);

  static String _norm(String s) => s.trim().toLowerCase();
}
