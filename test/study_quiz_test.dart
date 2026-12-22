import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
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
    test('một phiên học: Tốt, Quên (gặp lại), Dễ', () async {
      final env = await _envWithWords(2);
      final tracker = ProgressTracker();
      final provider = StudyProvider(
        repository: env.studyRepository,
        tracker: tracker,
        reminders: env.reminders,
        dailyGoal: () => 10,
        clock: () => _now,
      );

      await provider.refresh();
      expect(provider.newCount, 2);
      expect(provider.dueCount, 0);

      expect(await provider.startSession(), isTrue);
      expect(provider.remaining, 2);

      await provider.rate(ReviewRating.good);
      expect(provider.remaining, 1);
      expect(provider.sessionCompleted, 1);

      await provider.rate(ReviewRating.forgot);
      expect(provider.remaining, 1, reason: 'thẻ quên được đưa về cuối hàng đợi');
      expect(provider.isSessionFinished, isFalse);

      await provider.rate(ReviewRating.easy);
      expect(provider.isSessionFinished, isTrue);
      expect(provider.ratingCounts, [1, 0, 1, 1]);
      expect(env.reminders.rescheduleCount, 1);
      expect(env.words.items.every((w) => w.nextReview != null), isTrue);

      await provider.refresh();
      expect(provider.newCount, 0);
      expect(provider.todayCount, 2);
    });

    test('số từ mới bị giới hạn bởi mục tiêu mỗi ngày', () async {
      final env = await _envWithWords(8);
      final provider = StudyProvider(
        repository: env.studyRepository,
        tracker: ProgressTracker(),
        reminders: env.reminders,
        dailyGoal: () => 3,
        clock: () => _now,
      );
      await provider.refresh();
      expect(provider.newCount, 3);

      await provider.startSession();
      expect(provider.sessionTotal, 3);
    });

    test('không có thẻ nào thì không bắt đầu phiên', () async {
      final env = await _envWithWords(0);
      final provider = StudyProvider(
        repository: env.studyRepository,
        tracker: ProgressTracker(),
        reminders: env.reminders,
        dailyGoal: () => 10,
        clock: () => _now,
      );
      expect(await provider.startSession(), isFalse);
    });
  });

  group('StatsProvider', () {
    test('tính streak và tiến độ mục tiêu từ lịch sử học', () async {
      final env = await _envWithWords(3);
      final study = StudyProvider(
        repository: env.studyRepository,
        tracker: ProgressTracker(),
        reminders: env.reminders,
        dailyGoal: () => 4,
        clock: () => _now,
      );
      await study.startSession();
      await study.rate(ReviewRating.good);
      await study.rate(ReviewRating.good);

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
  });
}
