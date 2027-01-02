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

  /// [synonymPool] là nơi tìm từ đồng nghĩa cho dạng điền từ, mặc định là [pool].
  static List<QuizQuestion> build({
    required List<Word> pool,
    List<Word>? synonymPool,
    required QuizMode mode,
    required int count,
    required Random random,
  }) {
    final shuffled = [...pool]..shuffle(random);

    if (mode == QuizMode.matching) {
      // Mỗi câu là một bảng 4 cặp từ - nghĩa; số câu bằng khoảng count / 5.
      final rounds = (count / 5).ceil().clamp(1, 10);
      final size = pool.length < pairsPerRound ? pool.length : pairsPerRound;
      final queue = [...shuffled];
      return [
        for (var r = 0; r < rounds; r++)
          () {
            final chunk = _pickPairs(queue, size);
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
            alsoCorrect: _synonyms(w, synonymPool ?? pool),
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
    final candidates = pool
        .where((x) => x.id != target.id && _norm(pick(x)) != _norm(correct))
        .toList()
      ..shuffle(random);
    // Phương án nhiễu không được chung nghĩa với từ đang hỏi, nếu không câu hỏi có hai đáp án.
    // Phạm vi quá ít từ thì mới dùng tới từ chung một phần nghĩa, không bao giờ dùng từ đồng nghĩa.
    final others = <String>{
      for (final x in candidates)
        if (!_sharesSense(x, target)) pick(x),
      for (final x in candidates)
        if (!_covers(x, target)) pick(x),
    };
    return [correct, ...others.take(3)]..shuffle(random);
  }

  /// Lấy [size] từ ở đầu [queue] sao cho không có hai từ chung nghĩa, rồi đưa chúng về cuối hàng.
  static List<Word> _pickPairs(List<Word> queue, int size) {
    final chunk = <Word>[];
    for (final w in queue) {
      if (chunk.length == size) break;
      if (chunk.every((c) => !_sharesSense(c, w) && _norm(c.word) != _norm(w.word))) {
        chunk.add(w);
      }
    }
    for (final w in queue) {
      if (chunk.length == size) break;
      if (!chunk.contains(w)) chunk.add(w);
    }
    queue
      ..removeWhere(chunk.contains)
      ..addAll(chunk);
    return chunk;
  }

  /// Các nghĩa riêng của một từ: "sắt; là (ủi)" gồm "sắt" và "là (ủi)".
  static Set<String> _senses(Word w) => {
        for (final s in w.meaning.split(RegExp('[;,]')))
          if (s.trim().isNotEmpty) _norm(s),
      };

  static bool _sharesSense(Word a, Word b) =>
      _senses(a).intersection(_senses(b)).isNotEmpty;

  /// [candidate] có đủ mọi nghĩa nêu trong đề của [target].
  static bool _covers(Word candidate, Word target) =>
      _senses(candidate).containsAll(_senses(target));

  static Set<String> _synonyms(Word target, List<Word> pool) => {
        for (final w in pool)
          if (_norm(w.word) != _norm(target.word) && _covers(w, target)) w.word,
      };

  static bool isCorrect(QuizQuestion q, String given) =>
      _norm(given) == _norm(q.correct) ||
      q.alsoCorrect.any((w) => _norm(w) == _norm(given));

  static String _norm(String s) => s.trim().toLowerCase();
}
