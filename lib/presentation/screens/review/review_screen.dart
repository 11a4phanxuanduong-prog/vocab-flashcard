import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/study_repository.dart';
import '../../providers/locale_provider.dart';
import '../../providers/progress_tracker.dart';
import '../words/word_details_screen.dart';

enum _Status { due, learning, memorized }

enum _Filter { all, due, hard, learning, memorized }

/// Ôn từ vựng: danh sách từ đã học kèm trạng thái và lịch ôn (lặp lại ngắt quãng SM-2).
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _search = TextEditingController();
  List<Word> _words = [];
  List<HardWord> _hard = [];
  bool _loading = true;
  String? _error;
  _Filter _filter = _Filter.all;
  String _query = '';

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final repo = context.read<StudyRepository>();
      final words = await repo.getReviewWords();
      final hard = await repo.getHardWords();
      if (!mounted) return;
      setState(() {
        _words = words;
        _hard = hard;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.tr(
          'Không tải được danh sách từ. Vui lòng thử lại.',
          'Could not load the word list. Please try again.',
        );
      });
    }
  }

  _Status _statusOf(Word w) {
    final next = w.nextReview;
    final endOfToday = _today.add(const Duration(days: 1));
    if (next != null && next.isBefore(endOfToday)) return _Status.due;
    return w.mastery == MasteryLevel.mastered ? _Status.memorized : _Status.learning;
  }

  int _daysUntil(Word w) {
    final next = w.nextReview;
    if (next == null) return 0;
    final d = DateTime(next.year, next.month, next.day);
    return d.difference(_today).inDays;
  }

  List<Word> get _visible {
    final q = _query.trim().toLowerCase();
    final source = _filter == _Filter.hard ? [for (final h in _hard) h.word] : _words;
    return source.where((w) {
      final s = _statusOf(w);
      final okFilter = switch (_filter) {
        _Filter.all || _Filter.hard => true,
        _Filter.due => s == _Status.due,
        _Filter.learning => s == _Status.learning,
        _Filter.memorized => s == _Status.memorized,
      };
      if (!okFilter) return false;
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) || w.meaning.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _memorize(Word w) async {
    final repo = context.read<StudyRepository>();
    final tracker = context.read<ProgressTracker>();
    final messenger = ScaffoldMessenger.of(context);
    final msg = context.tr('Đã đánh dấu "${w.word}" là đã thuộc', 'Marked "${w.word}" as memorized');
    await repo.markMemorized(w.id!, DateTime.now());
    tracker.bump();
    await _load();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  void _startHard() {
    Navigator.of(context)
        .pushNamed(
          AppRoutes.flashcard,
          arguments: FlashcardArgs(
            title: context.tr('Từ hay sai', 'Difficult words'),
            mode: FlashcardMode.hard,
          ),
        )
        .then((_) => _load());
  }

  void _start(int dueCount) {
    if (dueCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr(
            'Hôm nay không có từ nào đến hạn ôn.',
            'No words are due for review today.',
          )),
        ),
      );
      return;
    }
    Navigator.of(context)
        .pushNamed(
          AppRoutes.flashcard,
          arguments: FlashcardArgs(title: context.tr('Ôn tập', 'Review')),
        )
        .then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = _words.where((w) => _statusOf(w) == _Status.due).length;
    final tomorrow = _words.where((w) => _statusOf(w) != _Status.due && _daysUntil(w) == 1).length;
    final week = _words
        .where((w) => _statusOf(w) != _Status.due && _daysUntil(w) >= 1 && _daysUntil(w) <= 7)
        .length;
    final list = _visible;
    final wrong = {for (final h in _hard) h.word.id: h.wrongCount};
    final hardMode = _filter == _Filter.hard;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: context.tr('Quay lại', 'Back'),
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ],
                      ),
                      Text(
                        context.tr('Ôn tập', 'Review'),
                        style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          'Ôn từ đúng lúc bạn sắp quên chúng',
                          'Review words right before you forget them',
                        ),
                        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      _ScheduleCard(due: due, tomorrow: tomorrow, week: week),
                      const SizedBox(height: 12),
                      _SearchBar(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 12),
                      _Chips(
                        filter: _filter,
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                      const SizedBox(height: 12),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_error != null)
                        _Empty(icon: Icons.error_outline, text: _error!)
                      else if (list.isEmpty)
                        _Empty(
                          icon: Icons.inbox_outlined,
                          text: hardMode && _hard.isEmpty
                              ? context.tr(
                                  'Chưa có từ nào sai từ 2 lần trở lên.',
                                  'No words missed two or more times yet.',
                                )
                              : _words.isEmpty
                              ? context.tr(
                                  'Chưa có từ nào để ôn. Hãy học một bài flashcard trước.',
                                  'Nothing to review yet. Study a flashcard lesson first.',
                                )
                              : context.tr('Không có từ nào khớp.', 'No matching words.'),
                        )
                      else
                        for (final w in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _WordTile(
                              word: w,
                              status: _statusOf(w),
                              days: _daysUntil(w),
                              wrongCount: hardMode ? wrong[w.id] : null,
                              scheduled: w.nextReview != null,
                              onMemorize: () => _memorize(w),
                            ),
                          ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: FilledButton.icon(
                    onPressed: !hardMode
                        ? () => _start(due)
                        : (_hard.isEmpty ? null : _startHard),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      hardMode
                          ? context.tr('Luyện từ hay sai (${_hard.length})',
                              'Practise difficult words (${_hard.length})')
                          : due > 0
                          ? context.tr('Bắt đầu ôn ($due)', 'Start Review ($due)')
                          : context.tr('Bắt đầu ôn', 'Start Review'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.due, required this.tomorrow, required this.week});

  final int due;
  final int tomorrow;
  final int week;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final date = context.tr('Hôm nay · ${now.day}/${now.month}', 'Today · ${now.day}/${now.month}');
    Widget stat(int n, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$n',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Lịch ôn', 'Review schedule'),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              Text(date,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              stat(due, context.tr('Hôm nay', 'Due today')),
              stat(tomorrow, context.tr('Ngày mai', 'Tomorrow')),
              stat(week, context.tr('Tuần này', 'This week')),
            ],
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: context.tr('Tìm từ hoặc nghĩa', 'Search words or meanings'),
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.filter, required this.onChanged});

  final _Filter filter;
  final ValueChanged<_Filter> onChanged;

  @override
  Widget build(BuildContext context) {
    final labels = {
      _Filter.all: context.tr('Tất cả', 'All'),
      _Filter.due: context.tr('Đến hạn', 'Due'),
      _Filter.hard: context.tr('Hay sai', 'Difficult'),
      _Filter.learning: context.tr('Đang học', 'Learning'),
      _Filter.memorized: context.tr('Đã thuộc', 'Memorized'),
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final f in _Filter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[f]!),
                selected: filter == f,
                onSelected: (_) => onChanged(f),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: filter == f ? Colors.white : Theme.of(context).colorScheme.onSurface,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              ),
            ),
        ],
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({
    required this.word,
    required this.status,
    required this.days,
    required this.scheduled,
    required this.onMemorize,
    this.wrongCount,
  });

  final Word word;
  final _Status status;
  final int days;

  /// false: từ mới gặp trong quiz, chưa học bằng flashcard nên chưa có lịch ôn.
  final bool scheduled;
  final int? wrongCount;
  final VoidCallback onMemorize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, bg, fg) = switch (status) {
      _Status.due => (context.tr('Đến hạn', 'Due'), const Color(0xFFFFE4E6), const Color(0xFFE11D48)),
      _Status.learning => (context.tr('Đang học', 'Learning'), const Color(0xFFFFF4D6), const Color(0xFFB45309)),
      _Status.memorized => (context.tr('Đã thuộc', 'Memorized'), const Color(0xFFC6F5E9), const Color(0xFF0F766E)),
    };

    final wrongText = wrongCount == null
        ? ''
        : context.tr('Sai $wrongCount lần · ', 'Missed $wrongCount times · ');
    final schedule = !scheduled
        ? context.tr('Chưa có lịch ôn', 'Not scheduled yet')
        : switch (status) {
      _Status.due => days < 0
          ? context.tr('Quá hạn ${-days} ngày', 'Overdue by ${-days} d')
          : context.tr('Hôm nay', 'Due today'),
      _ => days == 1
          ? context.tr('Tiếp theo: ngày mai', 'Next: tomorrow')
          : context.tr('Tiếp theo: sau $days ngày', 'Next: in $days days'),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => WordDetailsScreen(word: word)),
        ),
        child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 6,
                    children: [
                      Text(word.word, style: theme.textTheme.titleMedium?.copyWith(fontSize: 17)),
                      if (word.phonetic.isNotEmpty)
                        Text(
                          word.phonetic,
                          style: TextStyle(
                              fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    word.meaning,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '$wrongText$schedule',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (status != _Status.memorized)
              Tooltip(
                message: context.tr('Đánh dấu đã thuộc', 'Mark as Memorized'),
                child: Material(
                  color: const Color(0xFFC6F5E9),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onMemorize,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_rounded, size: 15, color: Color(0xFF0F766E)),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('Đã thuộc', 'Memorized'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              const Icon(Icons.verified_rounded, color: Color(0xFF10B981)),
          ],
        ),
      ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 44, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
