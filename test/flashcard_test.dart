import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vocab_flashcard/app.dart';
import 'package:vocab_flashcard/app_providers.dart';
import 'package:vocab_flashcard/core/constants/app_constants.dart';
import 'package:vocab_flashcard/core/utils/sm2.dart';
import 'package:vocab_flashcard/core/utils/streak.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/data/repositories/settings_repository.dart';
import 'package:vocab_flashcard/presentation/providers/flashcard_session.dart';
import 'package:vocab_flashcard/presentation/providers/progress_tracker.dart';
import 'package:vocab_flashcard/presentation/providers/theme_provider.dart';

import 'support/fakes.dart';

final _now = DateTime(2026, 12, 9, 10);

Word _w(int deckId, String word, String meaning) => Word(
      deckId: deckId,
      word: word,
      phonetic: '/$word/',
      meaning: meaning,
      createdAt: DateTime(2026, 1, 1),
    );

Future<(FlashcardSession, TestEnv, ProgressTracker)> _session({int count = 3}) async {
  final env = TestEnv();
  for (var i = 0; i < count; i++) {
    await env.words.insert(_w(1, 'word$i', 'nghĩa $i'));
  }
  final tracker = ProgressTracker();
  final session = FlashcardSession(
    words: await env.words.getByDeck(1),
    study: env.studyRepository,
    wordRepository: env.words,
    tracker: tracker,
    reminders: env.reminders,
    clock: () => _now,
    random: Random(1),
  );
  return (session, env, tracker);
}

void main() {
  group('FlashcardSession', () {
    test('lật thẻ đếm số thẻ đã mở, lật lại không đếm thêm', () async {
      final (s, _, _) = await _session();
      expect(s.openedCount, 0);
      s.flip();
      expect(s.flipped, isTrue);
      s.flip();
      s.flip();
      expect(s.openedCount, 1);
      s.next();
      expect(s.flipped, isFalse, reason: 'sang thẻ mới thì úp lại');
    });

    test('đi tới/lui trong giới hạn', () async {
      final (s, _, _) = await _session();
      expect(s.isFirst, isTrue);
      s.previous();
      expect(s.index, 0);
      s.next();
      s.next();
      s.next();
      expect(s.index, 2);
      expect(s.isLast, isTrue);
      s.previous();
      expect(s.index, 1);
    });

    test('chấm mức nhớ lưu lịch SM-2 và chỉ chấm một lần mỗi thẻ', () async {
      final (s, env, _) = await _session();
      expect(await s.rate(ReviewRating.good), isTrue);
      expect(s.ratedCount, 1);
      expect(s.currentRating, ReviewRating.good);
      final saved = (await env.words.getByDeck(1)).first;
      expect(saved.repetitions, 1);
      expect(saved.nextReview, isNotNull);
      expect(await s.rate(ReviewRating.easy), isFalse, reason: 'đã chấm thẻ này rồi');
      expect(s.ratingCounts, [0, 0, 1, 0]);
    });

    test('hoàn thành báo thống kê và nhắc học đúng một lần, chỉ khi có thẻ đã chấm', () async {
      final (s, env, tracker) = await _session();
      await s.finish();
      expect(tracker.revision, 0);
      expect(env.reminders.rescheduleCount, 0);

      await s.rate(ReviewRating.hard);
      await s.finish();
      await s.finish();
      expect(tracker.revision, 1);
      expect(env.reminders.rescheduleCount, 1);
    });

    test('đánh dấu yêu thích được lưu', () async {
      final (s, env, _) = await _session();
      await s.toggleFavorite();
      expect(s.current!.isFavorite, isTrue);
      expect((await env.words.getByDeck(1)).first.isFavorite, isTrue);
      await s.toggleFavorite();
      expect(s.current!.isFavorite, isFalse);
    });

    test('xáo trộn đưa về thẻ đầu và giữ nguyên số thẻ', () async {
      final (s, _, _) = await _session(count: 6);
      s.next();
      s.shuffle();
      expect(s.index, 0);
      expect(s.total, 6);
      expect(s.words.map((w) => w.word).toSet().length, 6);
    });

    test('gợi ý số ngày ôn khớp với SM-2', () async {
      final (s, _, _) = await _session();
      expect(s.previewDays(ReviewRating.forgot), 1);
      expect(s.previewDays(ReviewRating.good), 1);
    });
  });

  group('Streak', () {
    test('mốc chúc mừng', () {
      expect(Streak.isMilestone(7), isTrue);
      expect(Streak.isMilestone(8), isFalse);
      expect(Streak.nextMilestone(8), 14);
      expect(Streak.nextMilestone(365), isNull);
    });

    test('nội dung banner và hộp chúc mừng', () {
      expect(Streak.bannerText(0, studiedToday: false), contains('bắt đầu chuỗi'));
      expect(Streak.bannerText(5, studiedToday: true), contains('đã học rồi'));
      expect(Streak.bannerText(5, studiedToday: false), contains('bỏ lỡ là mất chuỗi'));
      expect(Streak.celebration(7, extendedToday: true), contains('Mốc 7'));
      expect(Streak.celebration(4, extendedToday: true), contains('tăng lên 4'));
      expect(Streak.celebration(4, extendedToday: false), contains('hiện tại: 4'));
    });
  });

  group('màn hình', () {
    Future<TestEnv> openApp(WidgetTester tester, {int due = 0}) async {
      SharedPreferences.setMockInitialValues({});
      final env = TestEnv(decks: [
        Deck(
          id: 1,
          name: 'Bài 1',
          topic: 'Con người & gia đình',
          groupName: 'Từ vựng A1',
          createdAt: DateTime(2026, 1, 1),
        ),
      ]);
      for (final w in ['mother', 'father', 'sister']) {
        await env.words.insert(_w(1, w, 'nghĩa $w'));
      }
      if (due > 0) {
        final all = await env.words.getByDeck(1);
        final overdue = all.first.copyWith(
          nextReview: DateTime.now().subtract(const Duration(days: 1)),
          repetitions: 1,
        );
        await env.words.update(overdue);
      }
      final theme = ThemeProvider(SettingsRepository());
      await theme.load();
      await tester.pumpWidget(MultiProvider(
        providers: buildAppProviders(themeProvider: theme, deps: env.deps()),
        child: const VocabApp(),
      ));
      await tester.pump(AppConstants.splashDuration);
      await tester.pumpAndSettle();
      return env;
    }

    testWidgets('chỉ còn 4 tab, không còn tab Học', (tester) async {
      await openApp(tester);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.widgetWithText(NavigationDestination, 'Học'), findsNothing);
    });

    testWidgets('banner chuỗi ngày hiện ở màn Bộ từ', (tester) async {
      await openApp(tester);
      expect(find.text('Chưa có chuỗi ngày học'), findsOneWidget);
      expect(find.textContaining('bắt đầu chuỗi'), findsOneWidget);
    });

    testWidgets('nhóm › chủ đề › bài: chạm bài mở flashcard, lật, chấm và hoàn thành', (tester) async {
      final env = await openApp(tester);

      await tester.tap(find.text('Từ vựng A1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con người & gia đình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bài 1 · 3 từ'));
      await tester.pumpAndSettle();

      expect(find.text('Con người & gia đình · Bài 1'), findsOneWidget);
      expect(find.text('1/3'), findsWidgets);
      expect(find.text('Đã mở 0/3 thẻ'), findsOneWidget);
      expect(find.text('Lật thẻ'), findsOneWidget);
      expect(find.text('Trước'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Trước')).onPressed,
          isNull);

      // Lật thẻ rồi chấm Tốt: sang thẻ kế.
      await tester.tap(find.text('Lật thẻ'));
      await tester.pumpAndSettle();
      expect(find.text('Đã mở 1/3 thẻ'), findsOneWidget);
      await tester.tap(find.text('Tốt'));
      await tester.pumpAndSettle();
      expect(find.text('2/3'), findsWidgets);

      // Hai thẻ còn lại: lật và chấm; thẻ cuối chấm xong thì hiện tổng kết và chuỗi ngày.
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Lật thẻ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(i == 0 ? 'Dễ' : 'Khó'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Hoàn thành bài học'), findsOneWidget);
      expect(find.textContaining('Chuỗi tăng lên 1 ngày'), findsOneWidget);
      expect(env.reminders.streakNotifications, [1]);

      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
      expect(find.text('Chuỗi 1 ngày liên tiếp'), findsOneWidget);
    });

    testWidgets('thẻ Ôn hôm nay mở phiên ôn các từ đến hạn', (tester) async {
      await openApp(tester, due: 1);
      expect(find.text('Ôn hôm nay'), findsOneWidget);
      expect(find.text('1 từ đến hạn ôn'), findsOneWidget);
      await tester.tap(find.text('Ôn ngay'));
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsWidgets);
      expect(find.text('Hoàn thành'), findsOneWidget);
    });
  });
}
