import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/core/utils/quiz_builder.dart';
import 'package:vocab_flashcard/core/utils/sm2.dart';
import 'package:vocab_flashcard/data/models/quiz_models.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/presentation/providers/progress_tracker.dart';
import 'package:vocab_flashcard/presentation/providers/quiz_provider.dart';
import 'package:vocab_flashcard/presentation/providers/stats_provider.dart';
import 'package:vocab_flashcard/presentation/providers/study_provider.dart';

import 'support/fakes.dart';

Word _w(String word, String meaning) => Word(
      deckId: 1,
      word: word,
      meaning: meaning,
      createdAt: DateTime(2026, 1, 1),
    );

final _now = DateTime(2026, 11, 26, 10);

Future<TestEnv> _envWithWords(int n) async {
  final env = TestEnv();
  for (var i = 0; i < n; i++) {
    await env.words.insert(_w('word$i', 'nghĩa $i'));
  }
  return env;
}

void main() {
  group('StudyProvider', () {
    StudyProvider build(TestEnv env, {int goal = 10}) => StudyProvider(
          repository: env.studyRepository,
          tracker: ProgressTracker(),
          dailyGoal: () => goal,
          clock: () => _now,
        );

    test('phiên hôm nay: từ đến hạn trước, rồi từ mới cho đủ mục tiêu', () async {
      final env = await _envWithWords(8);
      env.words.items[5] = env.words.items[5].copyWith(
        nextReview: _now.subtract(const Duration(days: 1)),
      );
      final provider = build(env, goal: 3);
      await provider.refresh();
      expect(provider.dueCount, 1);
      expect(provider.newCount, 3);
      expect(
        (await provider.todayWords()).map((w) => w.word),
        ['word5', 'word0', 'word1', 'word2'],
      );
    });

    test('đã học một phần thì chỉ lấy thêm từ mới còn thiếu, đủ rồi thì thôi', () async {
      final env = await _envWithWords(8);
      final provider = build(env, goal: 3);
      Future<void> learn(int i) => env.studyRepository.applyReview(
            Sm2.apply(env.words.items[i], ReviewRating.good, _now),
            rating: ReviewRating.good,
            source: 'flashcard',
            at: _now,
          );
      await learn(0);
      await learn(1);
      await provider.refresh();
      expect(provider.newCount, 1);
      expect((await provider.todayWords()).map((w) => w.word), ['word2']);

      await learn(2);
      await provider.refresh();
      expect(provider.totalToStudy, 0);
      expect(await provider.todayWords(), isEmpty);
    });
  });

  group('StatsProvider', () {
    test('tính streak và tiến độ mục tiêu từ lịch sử học', () async {
      final env = await _envWithWords(3);
      for (final w in env.words.items.take(2).toList()) {
        await env.studyRepository.applyReview(
          Sm2.apply(w, ReviewRating.good, _now),
          rating: ReviewRating.good,
          source: 'flashcard',
          at: _now,
        );
      }

      final stats = StatsProvider(
        repository: env.studyRepository,
        tracker: ProgressTracker(),
        dailyGoal: () => 4,
        clock: () => _now,
      );
      await stats.load();

      expect(stats.todayCount, 2);
      expect(stats.streak, 1);
      expect(stats.goalProgress, closeTo(0.5, 1e-9));
      expect(stats.mastery.reduce((a, b) => a + b), 3);
    });
  });

  group('QuizProvider', () {
    QuizProvider build(TestEnv env) => QuizProvider(
          quizRepository: env.quizRepository,
          studyRepository: env.studyRepository,
          tracker: ProgressTracker(),
          reminders: env.reminders,
          random: Random(7),
          clock: () => _now,
        );

    test('trắc nghiệm cần ít nhất 4 từ', () async {
      final env = await _envWithWords(3);
      final quiz = build(env)..setMode(QuizMode.chooseMeaning);
      expect(await quiz.start(), isFalse);
      expect(quiz.setupError, isNotNull);
    });

    test('làm hết bài, chấm điểm, lưu lịch sử và cập nhật SM-2', () async {
      final env = await _envWithWords(5);
      // Chỉ từ đã đến hạn mới được quiz cập nhật lịch ôn.
      final yesterday = _now.subtract(const Duration(days: 1));
      for (var i = 0; i < env.words.items.length; i++) {
        env.words.items[i] = env.words.items[i].copyWith(nextReview: yesterday);
      }
      final quiz = build(env)
        ..setMode(QuizMode.chooseMeaning)
        ..setCount(5);

      expect(await quiz.start(), isTrue);
      for (var i = 0; i < 5; i++) {
        // 4 câu đúng, 1 câu sai
        await quiz.submit(i == 4 ? '(sai)' : quiz.current!.correct);
        await quiz.next();
      }

      expect(quiz.isFinished, isTrue);
      expect(quiz.result!.correct, 4);
      expect(quiz.result!.total, 5);
      expect(quiz.history.length, 1);
      expect(env.quizRepository.results.single.correct, 4);
      expect(env.words.items.where((w) => w.nextReview!.isAfter(yesterday)).length, 5);
    });

    test('quiz không đổi lịch ôn của từ chưa học hoặc chưa đến hạn', () async {
      final env = await _envWithWords(5);
      final later = _now.add(const Duration(days: 10));
      env.words.items[0] = env.words.items[0].copyWith(nextReview: later);
      final quiz = build(env)
        ..setMode(QuizMode.chooseMeaning)
        ..setCount(5);

      await quiz.start();
      for (var i = 0; i < 5; i++) {
        await quiz.submit(quiz.current!.correct);
        await quiz.next();
      }

      expect(env.words.items[0].nextReview, later);
      expect(env.words.items[0].repetitions, 0);
      expect(env.words.items.skip(1).every((w) => w.nextReview == null), isTrue);
    });

    test('điền từ: chấm đúng không phân biệt hoa thường', () async {
      final env = await _envWithWords(2);
      final quiz = build(env)
        ..setMode(QuizMode.typeWord)
        ..setCount(1);
      await quiz.start();
      await quiz.submit(' ${quiz.current!.correct.toUpperCase()} ');
      expect(quiz.currentAnswer!.isCorrect, isTrue);
    });

    test('điền từ: từ đồng nghĩa ngoài phạm vi đề vẫn được tính đúng', () async {
      final env = TestEnv();
      await env.words.insert(_w('last', 'cuối cùng'));
      await env.words.insert(_w('finally', 'cuối cùng').copyWith(deckId: 2));
      await env.words.insert(_w('final', 'cuối cùng; trận chung kết').copyWith(deckId: 2));
      await env.words.insert(_w('first', 'đầu tiên').copyWith(deckId: 2));
      for (final (answer, ok) in [('Finally', true), ('final', true), ('first', false)]) {
        final quiz = build(env)
          ..setDeck(1, 'Bài 1')
          ..setMode(QuizMode.typeWord)
          ..setCount(1);
        await quiz.start();
        await quiz.submit(answer);
        expect(quiz.currentAnswer!.isCorrect, ok, reason: answer);
      }
    });

    test('ghép cặp sai: chỉ từ bị nhầm mới ghi "Quên"', () async {
      final env = await _envWithWords(4);
      final quiz = build(env)
        ..setMode(QuizMode.matching)
        ..setCount(5);
      for (var i = 0; i < 2; i++) {
        await quiz.start();
        await quiz.submitMatching(wrongIds: {env.words.items[0].id!, env.words.items[1].id!});
        expect(quiz.currentAnswer!.isCorrect, isFalse);
      }
      final hard = await env.studyRepository.getHardWords();
      expect(hard.map((h) => h.word.word).toSet(), {'word0', 'word1'});
      expect(hard.first.wrongCount, 2);
    });
  });

  group('QuizBuilder', () {
    test('không có hai đáp án đúng trong trắc nghiệm và ghép cặp', () {
      var id = 0;
      final pool = [
        for (final (w, m) in [
          ('last', 'cuối cùng'),
          ('finally', 'cuối cùng'),
          ('final', 'cuối cùng; trận chung kết'),
          ('new', 'mới'),
          ('old', 'cũ'),
          ('hot', 'nóng'),
          ('cold', 'lạnh'),
        ])
          _w(w, m).copyWith(id: ++id),
      ];
      const same = {'last', 'finally', 'final'};
      for (var seed = 0; seed < 40; seed++) {
        List<QuizQuestion> make(QuizMode mode) => QuizBuilder.build(
              pool: pool,
              mode: mode,
              count: 10,
              random: Random(seed),
            );
        for (final q in make(QuizMode.chooseWord)) {
          expect(q.options.length, 4);
          if (same.contains(q.correct)) {
            expect(q.options.where(same.contains), [q.correct]);
          }
        }
        for (final q in make(QuizMode.matching)) {
          expect(q.pairs.map((w) => w.id).toSet().length, 4);
          expect(q.pairs.where((w) => same.contains(w.word)).length, lessThanOrEqualTo(1));
        }
      }
    });
  });
}
