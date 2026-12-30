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
import 'package:vocab_flashcard/presentation/widgets/app_bottom_nav.dart';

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

    test('thẻ "Quên" quay lại cuối lượt cho tới khi nhớ, mỗi từ chỉ đếm một lần', () async {
      final (s, env, _) = await _session(count: 2);
      await s.rate(ReviewRating.forgot);
      expect(s.total, 3);
      s.next();
      await s.rate(ReviewRating.good);
      expect(s.isLast, isFalse);
      s.next();
      expect(s.isRelearning, isTrue);
      expect(s.current!.word, 'word0');
      expect(s.currentRating, isNull);
      await s.rate(ReviewRating.good);
      expect(s.isLast, isTrue);
      expect(s.ratedWordCount, 2);
      expect(s.ratingCounts, [1, 0, 1, 0]);
      expect((await env.words.getByDeck(1)).first.repetitions, 1);
    });

    test('luyện từ hay sai: từ chưa đến hạn giữ lịch ôn, trừ khi chấm Quên', () async {
      final env = TestEnv();
      final later = _now.add(const Duration(days: 5));
      for (final w in ['a', 'b']) {
        await env.words.insert(
          _w(1, w, 'nghĩa $w').copyWith(nextReview: later, intervalDays: 6, repetitions: 2),
        );
      }
      final s = FlashcardSession(
        words: await env.words.getByDeck(1),
        study: env.studyRepository,
        wordRepository: env.words,
        tracker: ProgressTracker(),
        reminders: env.reminders,
        practice: true,
        clock: () => _now,
      );
      expect(s.changesSchedule(ReviewRating.good), isFalse);
      await s.rate(ReviewRating.good);
      s.next();
      await s.rate(ReviewRating.forgot);
      final saved = await env.words.getByDeck(1);
      expect(saved[0].nextReview, later);
      expect(saved[1].intervalDays, 1);
      expect(await env.studyRepository.countStudiedOn(_now), 2);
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

  group('Streak song ngữ', () {
    test('có bản tiếng Anh cho banner và lời chúc', () {
      expect(Streak.bannerText(0, studiedToday: false, en: true), contains('start your streak'));
      expect(Streak.celebration(7, extendedToday: true, en: true), contains('7 days in a row'));
      expect(Streak.celebration(4, extendedToday: true, en: true), contains('grew to 4'));
    });
  });

  group('màn hình', () {
    Future<TestEnv> openApp(WidgetTester tester, {int due = 0}) async {
      SharedPreferences.setMockInitialValues({'onboarding_done': true});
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

    testWidgets('thanh tab có đúng 4 mục: Trang chủ, Học, Thống kê, Cài đặt', (tester) async {
      await openApp(tester);
      expect(find.byType(AppBottomNav), findsOneWidget);
      for (final label in ['Trang chủ', 'Học', 'Thống kê', 'Cài đặt']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Quiz'), findsNothing);
    });

    testWidgets('Trang chủ hiện chuỗi ngày học, mục tiêu và số liệu', (tester) async {
      await openApp(tester);
      expect(find.text('Chuỗi 0 ngày'), findsOneWidget);
      expect(find.text('Hãy bắt đầu chuỗi hôm nay'), findsOneWidget);
      expect(find.text('Mục tiêu học hôm nay'), findsOneWidget);
      expect(find.text('Tổng số từ'), findsOneWidget);
      expect(find.text('Cần ôn'), findsOneWidget);
    });

    testWidgets('nhóm › chủ đề › bài: chạm bài mở flashcard, chấm và hoàn thành', (tester) async {
      final env = await openApp(tester);

      await tester.tap(find.text('Học'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ vựng A1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con người & gia đình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bài 1 · 3 từ'));
      await tester.pumpAndSettle();

      expect(find.text('Flashcards'), findsOneWidget);
      expect(find.text('CON NGƯỜI & GIA ĐÌNH'), findsOneWidget);
      expect(find.text('01 / 03'), findsOneWidget);
      expect(find.text('TỪ 01'), findsOneWidget);
      for (final label in ['Quên', 'Khó', 'Tốt', 'Dễ']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Còn 3 thẻ trong phiên này'), findsOneWidget);

      // Lật thẻ để xem nghĩa.
      await tester.tap(find.text('mother'));
      await tester.pumpAndSettle();
      expect(find.text('nghĩa mother'), findsOneWidget);

      // Chấm "Tốt": sang thẻ kế.
      await tester.tap(find.text('Tốt'));
      await tester.pumpAndSettle();
      expect(find.text('02 / 03'), findsOneWidget);
      expect(find.text('Còn 2 thẻ trong phiên này'), findsOneWidget);

      // Hai thẻ còn lại; thẻ cuối chấm xong thì hiện tổng kết và chuỗi ngày.
      await tester.tap(find.text('Tốt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quên'));
      await tester.pumpAndSettle();

      // Thẻ vừa quên quay lại cuối lượt.
      expect(find.text('HỌC LẠI'), findsOneWidget);
      expect(find.text('04 / 04'), findsOneWidget);
      await tester.tap(find.text('Tốt'));
      await tester.pumpAndSettle();
      expect(find.text('Hoàn thành bài học'), findsOneWidget);
      expect(find.text('Đã chấm 3/3 thẻ.'), findsOneWidget);
      expect(find.textContaining('Chuỗi tăng lên 1 ngày'), findsOneWidget);
      expect(env.reminders.streakNotifications, [1]);

      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trang chủ'));
      await tester.pumpAndSettle();
      expect(find.text('Chuỗi 1 ngày'), findsOneWidget);
    });

    testWidgets('bốn nút mức nhớ hiện số ngày ôn và lưu đúng mức SM-2', (tester) async {
      final env = await openApp(tester);
      // Từ đã ôn 2 lần, khoảng ôn 6 ngày, EF 2,5: Quên 1, Khó 14, Tốt 15, Dễ 16 ngày.
      for (final w in await env.words.getByDeck(1)) {
        await env.words.update(w.copyWith(repetitions: 2, intervalDays: 6));
      }

      await tester.tap(find.text('Học'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ vựng A1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con người & gia đình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bài 1 · 3 từ'));
      await tester.pumpAndSettle();

      for (final days in [1, 14, 15, 16]) {
        expect(find.text('$days ngày'), findsOneWidget);
      }

      await tester.tap(find.text('Khó'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dễ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quên'));
      await tester.pumpAndSettle();

      final saved = await env.words.getByDeck(1);
      expect(saved.map((w) => w.intervalDays), [14, 16, 1]);
      await tester.tap(find.text('Tốt'));
      await tester.pumpAndSettle();
      expect(find.text('Quên 1 · Khó 1 · Dễ 1'), findsOneWidget);
    });

    testWidgets('Ôn tập: danh sách từ đến hạn, bắt đầu ôn mở flashcard', (tester) async {
      await openApp(tester, due: 1);

      await tester.tap(find.text('Học'));
      await tester.pumpAndSettle();
      expect(find.text('1 từ đến hạn'), findsOneWidget);
      await tester.tap(find.text('Ôn tập'));
      await tester.pumpAndSettle();

      expect(find.text('Lịch ôn'), findsOneWidget);
      expect(find.text('mother'), findsOneWidget);
      expect(find.text('Bắt đầu ôn (1)'), findsOneWidget);

      await tester.tap(find.text('Bắt đầu ôn (1)'));
      await tester.pumpAndSettle();
      expect(find.text('01 / 01'), findsOneWidget);
    });

    testWidgets('Trang chủ: Học hôm nay gộp từ đến hạn và từ mới', (tester) async {
      await openApp(tester, due: 1);
      expect(find.text('1 từ đến hạn • 2 từ mới'), findsOneWidget);
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      expect(find.text('01 / 03'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Tốt'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
      expect(find.text('Đã xong phần của hôm nay'), findsOneWidget);
    });

    testWidgets('Ôn tập: bộ lọc Hay sai liệt kê và luyện từ sai từ 2 lần', (tester) async {
      final env = await openApp(tester);
      final w = (await env.words.getByDeck(1)).first;
      for (var i = 0; i < 2; i++) {
        await env.studyRepository.applyReview(
          Sm2.apply(w, ReviewRating.forgot, DateTime.now()),
          rating: ReviewRating.forgot,
          source: 'flashcard',
          at: DateTime.now(),
        );
      }
      await tester.tap(find.text('Học'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ôn tập'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hay sai'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sai 2 lần'), findsOneWidget);
      await tester.tap(find.text('Luyện từ hay sai (1)'));
      await tester.pumpAndSettle();
      expect(find.text('01 / 01'), findsOneWidget);
    });

    testWidgets('Ôn tập: đánh dấu đã thuộc dời lịch ôn', (tester) async {
      final env = await openApp(tester, due: 1);

      await tester.tap(find.text('Học'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ôn tập'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Đánh dấu đã thuộc').first);
      await tester.pumpAndSettle();

      final w = (await env.words.getByDeck(1)).firstWhere((x) => x.word == 'mother');
      expect(w.mastery, MasteryLevel.mastered);
      expect(w.nextReview!.isAfter(DateTime.now().add(const Duration(days: 20))), isTrue);
      expect(find.text('Bắt đầu ôn'), findsOneWidget);
    });
  });
}
