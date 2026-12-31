import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/core/utils/quiz_builder.dart';
import 'package:vocab_flashcard/core/utils/sm2.dart';
import 'package:vocab_flashcard/core/utils/stats_calculator.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/deck_backup.dart';
import 'package:vocab_flashcard/data/models/quiz_models.dart';
import 'package:vocab_flashcard/data/models/word.dart';

Word _w(int id, String word, String meaning) => Word(
      id: id,
      deckId: 1,
      word: word,
      meaning: meaning,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('SM-2', () {
    final now = DateTime(2026, 11, 26, 9);

    test('các lần Tốt liên tiếp: 1 -> 6 -> interval*EF', () {
      var w = _w(1, 'a', 'x');
      w = Sm2.apply(w, ReviewRating.good, now);
      expect(w.intervalDays, 1);
      expect(w.repetitions, 1);

      w = Sm2.apply(w, ReviewRating.good, now);
      expect(w.intervalDays, 6);

      w = Sm2.apply(w, ReviewRating.good, now);
      expect(w.intervalDays, 15); // 6 * 2.5
      expect(w.easeFactor, closeTo(2.5, 1e-9)); // q=4 giữ nguyên EF
    });

    test('Quên: học lại từ đầu, ôn lại sau 1 ngày, giữ nguyên EF', () {
      var w = _w(1, 'a', 'x');
      w = Sm2.apply(w, ReviewRating.good, now);
      w = Sm2.apply(w, ReviewRating.good, now);
      final ef = w.easeFactor;

      w = Sm2.apply(w, ReviewRating.forgot, now);
      expect(w.repetitions, 0);
      expect(w.intervalDays, 1);
      expect(w.easeFactor, ef);
      expect(w.mastery, MasteryLevel.learning);
    });

    test('Dễ tăng EF, Khó giảm EF nhưng không thấp hơn 1.3', () {
      var easy = Sm2.apply(_w(1, 'a', 'x'), ReviewRating.easy, now);
      expect(easy.easeFactor, closeTo(2.6, 1e-9));

      var hard = _w(2, 'b', 'y');
      for (var i = 0; i < 20; i++) {
        hard = Sm2.apply(hard, ReviewRating.hard, now);
      }
      expect(hard.easeFactor, closeTo(Sm2.minEase, 1e-9));
    });

    test('ngày ôn tiếp theo tính từ đầu ngày và đạt "Đã thuộc" khi >= 21 ngày', () {
      var w = _w(1, 'a', 'x');
      for (var i = 0; i < 4; i++) {
        w = Sm2.apply(w, ReviewRating.easy, now);
      }
      expect(w.intervalDays, greaterThanOrEqualTo(21));
      expect(w.mastery, MasteryLevel.mastered);
      expect(
        w.nextReview,
        DateTime(2026, 11, 26 + w.intervalDays),
      );
    });
  });

  group('StatsCalculator', () {
    final today = DateTime(2026, 11, 26);
    DateTime d(int back) => DateTime(2026, 11, 26 - back);

    test('streak tính chuỗi ngày liên tiếp', () {
      expect(StatsCalculator.streak({d(0), d(1), d(2), d(4)}, today), 3);
    });

    test('hôm nay chưa học vẫn giữ chuỗi đến hôm qua', () {
      expect(StatsCalculator.streak({d(1), d(2)}, today), 2);
    });

    test('đứt chuỗi thì về 0', () {
      expect(StatsCalculator.streak({d(3), d(4)}, today), 0);
      expect(StatsCalculator.streak({}, today), 0);
    });

    test('gom theo ngày/tuần/tháng', () {
      final daily = {d(0): 5, d(1): 3, d(8): 2};

      final days = StatsCalculator.buckets(daily, StatsPeriod.day, today);
      expect(days.length, 7);
      expect(days.last.value, 5);
      expect(days[5].value, 3);

      final weeks = StatsCalculator.buckets(daily, StatsPeriod.week, today);
      expect(weeks.length, 8);
      expect(weeks.fold<int>(0, (a, b) => a + b.value), 10);

      final daysEn = StatsCalculator.buckets(daily, StatsPeriod.day, today, english: true);
      expect(daysEn.map((b) => b.label).toSet(), {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'});

      final months = StatsCalculator.buckets(daily, StatsPeriod.month, today);
      expect(months.length, 6);
      expect(months.last.value, 10);
    });
  });

  group('QuizBuilder', () {
    final pool = [
      _w(1, 'apple', 'quả táo'),
      _w(2, 'book', 'quyển sách'),
      _w(3, 'cat', 'con mèo'),
      _w(4, 'dog', 'con chó'),
      _w(5, 'egg', 'quả trứng'),
    ];

    test('trắc nghiệm có 4 lựa chọn khác nhau và chứa đáp án đúng', () {
      final qs = QuizBuilder.build(
        pool: pool,
        mode: QuizMode.chooseMeaning,
        count: 5,
        random: Random(1),
      );
      expect(qs.length, 5);
      for (final q in qs) {
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.options, contains(q.correct));
        expect(q.correct, q.word.meaning);
      }
    });

    test('dạng chọn từ dùng nghĩa làm câu hỏi', () {
      final qs = QuizBuilder.build(
        pool: pool,
        mode: QuizMode.chooseWord,
        count: 3,
        random: Random(2),
      );
      expect(qs.length, 3);
      for (final q in qs) {
        expect(q.prompt, q.word.meaning);
        expect(q.correct, q.word.word);
      }
    });

    test('dạng điền từ không có lựa chọn; chấm không phân biệt hoa thường/khoảng trắng', () {
      final qs = QuizBuilder.build(
        pool: pool,
        mode: QuizMode.typeWord,
        count: 1,
        random: Random(3),
      );
      final q = qs.single;
      expect(q.options, isEmpty);
      expect(QuizBuilder.isCorrect(q, '  ${q.correct.toUpperCase()} '), isTrue);
      expect(QuizBuilder.isCorrect(q, 'sai'), isFalse);
    });
  });


  test('DeckBackup toJson/fromJson giữ nguyên dữ liệu', () {
    final backup = DeckBackup(
      deck: Deck(
        name: 'IELTS',
        description: 'mô tả',
        colorIndex: 3,
        language: 'en-GB',
        createdAt: DateTime(2026, 5, 1),
      ),
      words: [
        _w(1, 'abundant', 'dồi dào').copyWith(
          phonetic: '/əˈbʌndənt/',
          partOfSpeech: 'adj',
          isFavorite: true,
          mastery: 1,
          intervalDays: 6,
          repetitions: 2,
          nextReview: DateTime(2026, 6, 1),
        ),
      ],
    );

    final back = DeckBackup.fromJson(backup.toJson());
    expect(back.deck.name, 'IELTS');
    expect(back.deck.colorIndex, 3);
    expect(back.deck.language, 'en-GB');
    expect(back.words.single.word, 'abundant');
    expect(back.words.single.isFavorite, isTrue);
    expect(back.words.single.intervalDays, 6);
    expect(back.words.single.nextReview, DateTime(2026, 6, 1));
  });

  test('khôi phục đổi id trong lịch sử học và quiz sang id mới', () {
    const history = HistoryBackup(
      logs: [
        {'word_id': 7, 'deck_id': 2, 'rating': 2, 'source': 'quiz', 'studied_at': 1},
        {'word_id': 99, 'deck_id': 50, 'rating': 2, 'source': 'flashcard', 'studied_at': 2},
      ],
      quizzes: [
        {'deck_id': 2, 'deck_name': 'A', 'mode': 'm', 'total': 5, 'correct': 4, 'taken_at': 3},
        {'deck_id': null, 'deck_name': 'Tất cả', 'mode': 'm', 'total': 5, 'correct': 4, 'taken_at': 4},
      ],
    );

    final mapped = history.remapped(wordIds: {7: 1001}, deckIds: {2: 30});

    expect(mapped.logs.first['word_id'], 1001);
    expect(mapped.logs.first['deck_id'], 30);
    // Từ và bộ đã bị xóa: id âm, không trùng từ mới.
    expect(mapped.logs.last['word_id'], -99);
    expect(mapped.logs.last['deck_id'], -50);
    expect(mapped.quizzes.map((q) => q['deck_id']), [30, null]);
  });
}
