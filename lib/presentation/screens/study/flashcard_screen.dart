import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/utils/sm2.dart';
import '../../../core/utils/streak.dart';
import '../../../data/models/deck.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/study_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/services/reminder_service.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/flashcard_session.dart';
import '../../providers/locale_provider.dart';
import '../../providers/progress_tracker.dart';
import '../../providers/stats_provider.dart';
import '../../providers/study_provider.dart';
import '../../widgets/flip_card.dart';
import '../words/word_details_screen.dart';

/// Học một bài bằng flashcard: lật thẻ, nghe phát âm, chấm Quên / Khó / Tốt / Dễ (SM-2).
///
/// [mode] cho biết thẻ lấy từ đâu: một bài, từ đến hạn, phiên hôm nay hoặc từ hay sai.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({
    super.key,
    required this.title,
    required this.mode,
    this.deck,
  });

  final String title;
  final FlashcardMode mode;
  final Deck? deck;

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  FlashcardSession? _session;
  String? _loadError;
  bool _studiedBefore = false;
  bool _celebrated = false;
  late final TtsService _tts;

  @override
  void initState() {
    super.initState();
    _tts = context.read<TtsService>();
    _studiedBefore = context.read<StatsProvider>().studiedToday;
    _load();
  }

  Future<void> _load() async {
    final study = context.read<StudyRepository>();
    final words = context.read<WordRepository>();
    final tracker = context.read<ProgressTracker>();
    final reminders = context.read<ReminderService>();
    final today = context.read<StudyProvider>();
    try {
      final now = DateTime.now();
      final endOfDay = DateTime(now.year, now.month, now.day + 1)
          .subtract(const Duration(milliseconds: 1));
      final list = switch (widget.mode) {
        FlashcardMode.lesson => await words.getByDeck(widget.deck!.id!),
        FlashcardMode.due => (await study.getDueWords(before: endOfDay))
            .take(StudyProvider.maxDuePerSession)
            .toList(),
        FlashcardMode.today => await today.todayWords(),
        FlashcardMode.hard => [for (final h in await study.getHardWords()) h.word],
      };
      if (!mounted) return;
      setState(() {
        _session = FlashcardSession(
          words: list,
          practice: widget.mode == FlashcardMode.hard,
          study: study,
          wordRepository: words,
          tracker: tracker,
          reminders: reminders,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadError = context.tr(
            'Không tải được thẻ. Vui lòng thử lại.',
            'Could not load the cards. Please try again.',
          ));
    }
  }

  @override
  void dispose() {
    _tts.stop();
    final s = _session;
    if (s != null) {
      s.finish();
      s.dispose();
    }
    super.dispose();
  }

  String get _language => widget.deck?.language ?? 'en-GB';

  /// Chấm thẻ hiện tại (nếu chưa chấm) rồi sang thẻ kế; thẻ cuối thì kết thúc bài.
  Future<void> _answer(FlashcardSession s, int rating) async {
    if (s.currentRating == null) {
      final ok = await s.rate(rating);
      if (!ok || !mounted) return;
    }
    if (s.isLast) {
      await _complete(s);
    } else {
      s.next();
    }
  }

  /// Hết bài: báo thống kê, hiện tổng kết và chúc mừng chuỗi ngày học.
  Future<void> _complete(FlashcardSession s) async {
    if (_celebrated) return;
    _celebrated = true;
    final stats = context.read<StatsProvider>();
    final reminders = context.read<ReminderService>();
    await s.finish();
    await stats.load();
    if (!mounted) return;

    final streak = stats.streak;
    final extended = !_studiedBefore && s.ratedCount > 0;
    if (extended) reminders.notifyStreak(streak);
    await showDialog<void>(
      context: context,
      builder: (c) => _CompleteDialog(
        total: s.wordCount,
        counts: s.ratingCounts,
        rated: s.ratedWordCount,
        streak: streak,
        extended: extended,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: _loadError != null
                      ? Center(child: Text(_loadError!))
                      : s == null
                          ? const Center(child: CircularProgressIndicator())
                          : s.isEmpty
                              ? _Empty(mode: widget.mode)
                              : ListenableBuilder(
                                  listenable: s,
                                  builder: (context, _) => _body(context, s),
                                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, FlashcardSession s) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final word = s.current!;
    final topic = (widget.deck?.topic.isNotEmpty ?? false)
        ? widget.deck!.topic
        : widget.title;
    final left = s.total - s.ratedCount;

    void speak() => _tts.speak(word.word, language: _language);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  topic.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: scheme.primary,
                  ),
                ),
              ),
              Text(
                '${(s.index + 1).toString().padLeft(2, '0')} / ${s.total.toString().padLeft(2, '0')}',
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (s.index + 1) / s.total,
              minHeight: 6,
              backgroundColor: scheme.primaryContainer,
              valueColor: AlwaysStoppedAnimation(scheme.primary),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -300 && !s.isLast) s.next();
                if (v > 300 && !s.isFirst) s.previous();
              },
              child: FlipCard(
                showBack: s.flipped,
                onTap: s.flip,
                front: _CardFace(
                  label: s.isRelearning
                      ? context.tr('HỌC LẠI', 'LEARN AGAIN')
                      : context.tr(
                          'TỪ ${(s.index + 1).toString().padLeft(2, '0')}',
                          'WORD ${(s.index + 1).toString().padLeft(2, '0')}',
                        ),
                  favorite: word.isFavorite,
                  onFavorite: s.toggleFavorite,
                  footer: context.tr('Chạm vào thẻ để xem nghĩa', 'Tap card to reveal meaning'),
                  child: _front(theme, word, speak),
                ),
                back: _CardFace(
                  label: context.tr('NGHĨA', 'MEANING'),
                  favorite: word.isFavorite,
                  onFavorite: s.toggleFavorite,
                  footer: context.tr('Chạm vào thẻ để xem lại từ', 'Tap card to see the word'),
                  child: _back(theme, word, speak),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            context.tr('Bạn nhớ từ này đến đâu?', 'How well did you know this word?'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final rating in ReviewRating.all) ...[
                if (rating != ReviewRating.all.first) const SizedBox(width: 8),
                Expanded(
                  child: _AnswerButton(
                    label: _ratingLabel(context, rating),
                    days: _daysFor(s, rating),
                    color: _ratingColor(scheme, rating),
                    selected: s.currentRating == rating,
                    onTap: () => _answer(s, rating),
                  ),
                ),
              ],
            ],
          ),
          if (s.error != null) ...[
            const SizedBox(height: 8),
            Text(s.error!, style: TextStyle(color: scheme.error)),
          ],
          const SizedBox(height: 12),
          Text(
            context.tr('Còn $left thẻ trong phiên này', '$left cards left in this session'),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _front(ThemeData theme, Word w, VoidCallback speak) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            w.word,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 40,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (w.phonetic.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              w.phonetic,
              style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 22),
          _SpeakButton(onTap: speak),
        ],
      );

  Widget _back(ThemeData theme, Word w, VoidCallback speak) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            w.word,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 18),
          ),
          if (w.partOfSpeech.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                w.partOfSpeech,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            w.meaning,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 26,
            ),
          ),
          if (w.example.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              w.example,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          _SpeakButton(onTap: speak),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => WordDetailsScreen(word: w)),
            ),
            child: Text(context.tr('Xem chi tiết', 'View details')),
          ),
        ],
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: [
          IconButton(
            tooltip: context.tr('Quay lại', 'Back'),
            icon: const Icon(Icons.chevron_left_rounded, size: 30),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              'Flashcards',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
            ),
          ),
          IconButton(
            tooltip: context.tr('Đóng', 'Close'),
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.tr('Nghe phát âm', 'Listen'),
      child: Material(
        color: scheme.primaryContainer,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.volume_up_rounded, color: scheme.primary, size: 24),
          ),
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.label,
    required this.footer,
    required this.favorite,
    required this.onFavorite,
    required this.child,
  });

  final String label;
  final String footer;
  final bool favorite;
  final VoidCallback onFavorite;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: scheme.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 40),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: scheme.primary,
                  ),
                ),
              ),
              SizedBox(
                width: 40,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: context.tr('Đánh dấu từ này', 'Bookmark this word'),
                  icon: Icon(
                    favorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: favorite ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  onPressed: onFavorite,
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(child: SingleChildScrollView(child: child)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.refresh_rounded, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  footer,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _ratingLabel(BuildContext context, int rating) => context.tr(
      ReviewRating.label(rating),
      const ['Forgot', 'Hard', 'Good', 'Easy'][rating],
    );

Color _ratingColor(ColorScheme scheme, int rating) {
  final dark = scheme.brightness == Brightness.dark;
  Color readable(Color c) => dark ? Color.lerp(c, Colors.white, 0.4)! : c;
  return switch (rating) {
    ReviewRating.forgot => readable(scheme.error),
    ReviewRating.hard => dark ? Colors.orange.shade300 : Colors.orange.shade900,
    ReviewRating.easy => dark ? Colors.green.shade300 : Colors.green.shade800,
    _ => readable(scheme.primary),
  };
}

/// Số ngày đến lần ôn sau nếu chọn [rating]. Thẻ đã chấm chỉ hiện ở mức đã chọn;
/// mức không làm đổi lịch ôn thì không hiện số ngày.
int? _daysFor(FlashcardSession s, int rating) {
  if (s.currentRating == null) {
    return s.changesSchedule(rating) ? s.previewDays(rating) : null;
  }
  return s.currentRating == rating ? s.current!.intervalDays : null;
}

/// Nút chấm mức nhớ: tên mức và số ngày đến lần ôn sau.
class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.days,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? days;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = days;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? color.withValues(alpha: 0.14) : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color, width: selected ? 2.5 : 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            height: 58,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color),
                  ),
                  if (d != null)
                    Text(
                      context.tr('$d ngày', d == 1 ? '1 day' : '$d days'),
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.mode});

  final FlashcardMode mode;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            switch (mode) {
              FlashcardMode.lesson => context.tr(
                  'Bài này chưa có từ nào.',
                  'This lesson has no words yet.',
                ),
              FlashcardMode.due => context.tr(
                  'Hôm nay không có từ nào đến hạn ôn. Hãy học thêm một bài mới.',
                  'No words are due today. Study a new lesson.',
                ),
              FlashcardMode.today => context.tr(
                  'Bạn đã học xong phần của hôm nay. Muốn học thêm, hãy mở một bài ở tab Học.',
                  "You are done for today. Open a lesson in the Learn tab to study more.",
                ),
              FlashcardMode.hard => context.tr(
                  'Chưa có từ nào sai từ 2 lần trở lên.',
                  'No words missed two or more times yet.',
                ),
            },
            textAlign: TextAlign.center,
          ),
        ),
      );
}

class _CompleteDialog extends StatelessWidget {
  const _CompleteDialog({
    required this.total,
    required this.counts,
    required this.rated,
    required this.streak,
    required this.extended,
  });

  final int total;
  final List<int> counts;
  final int rated;
  final int streak;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final en = !context.watch<LocaleProvider>().isVietnamese;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department_rounded,
                size: 34,
                color: streak > 0 ? Colors.deepOrange : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr('Hoàn thành bài học', 'Lesson complete'),
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Đã chấm $rated/$total thẻ.',
                'Rated $rated of $total cards.',
              ),
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (rated > 0) ...[
              const SizedBox(height: 4),
              Text(
                [
                  for (final r in ReviewRating.all)
                    if (counts[r] > 0) '${_ratingLabel(context, r)} ${counts[r]}',
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Text(
              rated == 0
                  ? context.tr(
                      'Chọn một mức nhớ (Quên, Khó, Tốt, Dễ) để bài học được tính vào chuỗi ngày học.',
                      'Rate your recall (Forgot, Hard, Good, Easy) so the lesson counts toward your streak.',
                    )
                  : Streak.celebration(streak, extendedToday: extended, en: en),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Xong', 'Done')),
            ),
          ],
        ),
      ),
    );
  }
}
