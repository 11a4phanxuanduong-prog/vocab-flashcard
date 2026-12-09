import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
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
import '../../providers/progress_tracker.dart';
import '../../providers/stats_provider.dart';
import '../../widgets/flip_card.dart';

/// Học một bài bằng flashcard: lật thẻ, nghe phát âm, đi tới/lui, chấm mức nhớ (SM-2).
///
/// Nếu [deck] là null thì đây là phiên "Ôn hôm nay" gồm các từ đã đến hạn ôn.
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
      if (mounted) setState(() => _loadError = 'Không tải được thẻ. Vui lòng thử lại.');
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

  Future<void> _rate(FlashcardSession s, int rating) async {
    final ok = await s.rate(rating);
    if (!ok || !mounted) return;
    if (s.isLast) {
      await _complete(s);
    } else {
      s.next();
    }
  }

  Future<void> _next(FlashcardSession s) async {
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
        opened: s.openedCount,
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

  void _openList() {
    final deck = widget.deck;
    if (deck == null) return;
    Navigator.of(context).pushNamed(AppRoutes.deckDetail, arguments: DeckDetailArgs(deck));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _session;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Đóng',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(widget.title, maxLines: 1, style: theme.textTheme.titleMedium),
        ),
        centerTitle: true,
        actions: s == null || s.isEmpty
            ? null
            : [
                ListenableBuilder(
                  listenable: s,
                  builder: (context, _) => IconButton(
                    tooltip: 'Đánh dấu từ này',
                    icon: Icon(
                      s.current!.isFavorite ? Icons.bookmark : Icons.bookmark_border,
                      color: s.current!.isFavorite ? theme.colorScheme.primary : null,
                    ),
                    onPressed: s.toggleFavorite,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    switch (v) {
                      case 'list':
                        _openList();
                      case 'shuffle':
                        s.shuffle();
                      case 'restart':
                        s.restart();
                    }
                  },
                  itemBuilder: (_) => [
                    if (widget.deck != null)
                      const PopupMenuItem(value: 'list', child: Text('Xem và sửa danh sách từ')),
                    const PopupMenuItem(value: 'shuffle', child: Text('Xáo trộn thẻ')),
                    const PopupMenuItem(value: 'restart', child: Text('Về thẻ đầu tiên')),
                  ],
                ),
              ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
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
      ),
    );
  }

  Widget _body(BuildContext context, FlashcardSession s) {
    final theme = Theme.of(context);
    final word = s.current!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Stack(
                children: [
                  // Lớp thẻ phía sau ló ra ở dưới, như ảnh mẫu.
                  Positioned.fill(
                    top: 14,
                    left: 28,
                    right: 28,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    bottom: 14,
                    child: FlipCard(
                      showBack: s.flipped,
                      onTap: s.flip,
                      front: _CardFace(
                        counter: '${s.index + 1}/${s.total}',
                        onSpeak: () => _tts.speak(word.word, language: _language),
                        child: _front(theme, word),
                      ),
                      back: _CardFace(
                        counter: '${s.index + 1}/${s.total}',
                        onSpeak: () => _tts.speak(word.word, language: _language),
                        child: _back(theme, word),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            'Đã mở ${s.openedCount}/${s.total} thẻ',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (s.flipped && s.currentRating == null)
            _RatingRow(session: s, onRate: (r) => _rate(s, r))
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: s.flip,
                icon: const Icon(Icons.flip),
                label: Text(
                  s.currentRating != null && s.flipped
                      ? 'Đã chấm: ${ReviewRating.label(s.currentRating!)}. Lật lại'
                      : 'Lật thẻ',
                ),
              ),
            ),
          if (s.error != null) ...[
            const SizedBox(height: 6),
            Text(s.error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: s.isFirst ? null : s.previous,
                  child: const Text('Trước'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: () => _next(s),
                  child: Text(s.isLast ? 'Hoàn thành' : 'Sau'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _front(ThemeData theme, Word w) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            w.word,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
          if (w.phonetic.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(w.phonetic, style: theme.textTheme.titleMedium),
          ],
        ],
      );

  Widget _back(ThemeData theme, Word w) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            w.word,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.outline),
          ),
          if (w.partOfSpeech.isNotEmpty) ...[
            const SizedBox(height: 8),
            Chip(label: Text(w.partOfSpeech), visualDensity: VisualDensity.compact),
          ],
          const SizedBox(height: 8),
          Text(
            w.meaning,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (w.example.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              w.example,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      );
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.counter, required this.onSpeak, required this.child});

  final String counter;
  final VoidCallback onSpeak;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                counter,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: IconButton.filledTonal(
              tooltip: 'Nghe phát âm',
              iconSize: 28,
              onPressed: onSpeak,
              icon: const Icon(Icons.volume_up),
            ),
          ),
          Center(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.session, required this.onRate});

  final FlashcardSession session;
  final void Function(int rating) onRate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = [scheme.error, Colors.orange.shade800, scheme.primary, Colors.green.shade700];

    return Row(
      children: [
        for (final r in ReviewRating.all)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: r == ReviewRating.easy ? 0 : 8),
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor: colors[r],
                ),
                onPressed: () => onRate(r),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(ReviewRating.label(r), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${session.previewDays(r)} ngày', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
      ],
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
                ? 'Hôm nay không có từ nào đến hạn ôn. Hãy học thêm một bài mới.'
                : 'Bài này chưa có từ nào. Mở menu để thêm từ.',
            textAlign: TextAlign.center,
          ),
        ),
      );
}

class _CompleteDialog extends StatelessWidget {
  const _CompleteDialog({
    required this.opened,
    required this.total,
    required this.counts,
    required this.rated,
    required this.streak,
    required this.extended,
  });

  final int opened;
  final int total;
  final List<int> counts;
  final int rated;
  final int streak;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Hoàn thành bài học'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Đã mở $opened/$total thẻ, chấm $rated thẻ.'),
          if (rated > 0) ...[
            const SizedBox(height: 6),
            Text(
              [
                for (final r in ReviewRating.all)
                  if (counts[r] > 0) '${ReviewRating.label(r)} ${counts[r]}',
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.local_fire_department,
                size: 36,
                color: streak > 0 ? Colors.deepOrange : theme.colorScheme.outline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rated == 0
                      ? 'Chấm mức nhớ (Quên/Khó/Tốt/Dễ) để bài học được tính vào chuỗi ngày học.'
                      : Streak.celebration(streak, extendedToday: extended),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Xong')),
      ],
    );
  }
}
