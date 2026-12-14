import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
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
import '../../widgets/flip_card.dart';
import '../words/word_details_screen.dart';

/// Học một bài bằng flashcard: lật thẻ, nghe phát âm, chấm "Cần luyện thêm" / "Đã biết" (SM-2).
///
/// Nếu [deck] là null thì đây là phiên "Ôn tập" gồm các từ đã đến hạn ôn.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key, required this.title, this.deck});

  final String title;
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
    try {
      final List<Word> list;
      if (widget.deck != null) {
        list = await words.getByDeck(widget.deck!.id!);
      } else {
        final now = DateTime.now();
        final endOfDay = DateTime(now.year, now.month, now.day + 1)
            .subtract(const Duration(milliseconds: 1));
        list = await study.getDueWords(before: endOfDay);
      }
      if (!mounted) return;
      setState(() {
        _session = FlashcardSession(
          words: list.take(widget.deck != null ? list.length : 30).toList(),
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
        total: s.total,
        counts: s.ratingCounts,
        rated: s.ratedCount,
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
                              ? _Empty(isReview: widget.deck == null)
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
                  label: context.tr(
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
              Expanded(
                child: _AnswerButton(
                  label: context.tr('Cần luyện thêm', 'Need Practice'),
                  selected: s.currentRating == ReviewRating.forgot,
                  filled: false,
                  onTap: () => _answer(s, ReviewRating.forgot),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AnswerButton(
                  label: context.tr('Đã biết', 'I Know It'),
                  selected: s.currentRating == ReviewRating.good,
                  filled: true,
                  onTap: () => _answer(s, ReviewRating.good),
                ),
              ),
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

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.selected,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = filled ? scheme.primary : scheme.surfaceContainerLowest;
    final fg = filled ? Colors.white : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? (filled ? scheme.onPrimaryContainer : scheme.primary)
                : (filled ? scheme.primary : scheme.outline),
            width: selected ? 2.5 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_rounded, size: 18, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: fg),
                    ),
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
  const _Empty({required this.isReview});

  final bool isReview;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            isReview
                ? context.tr(
                    'Hôm nay không có từ nào đến hạn ôn. Hãy học thêm một bài mới.',
                    'No words are due today. Study a new lesson.',
                  )
                : context.tr(
                    'Bài này chưa có từ nào.',
                    'This lesson has no words yet.',
                  ),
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
                  if (counts[ReviewRating.forgot] > 0)
                    '${context.tr('Cần luyện thêm', 'Need practice')} ${counts[ReviewRating.forgot]}',
                  if (counts[ReviewRating.good] > 0)
                    '${context.tr('Đã biết', 'Knew it')} ${counts[ReviewRating.good]}',
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Text(
              rated == 0
                  ? context.tr(
                      'Chọn "Cần luyện thêm" hoặc "Đã biết" để bài học được tính vào chuỗi ngày học.',
                      'Choose "Need Practice" or "I Know It" so the lesson counts toward your streak.',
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
