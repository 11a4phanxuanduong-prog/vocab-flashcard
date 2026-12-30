import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/quiz_models.dart';
import '../../../data/models/word.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/quiz_provider.dart';

const Color _okColor = Color(0xFF10B981);
const Color _badColor = Color(0xFFE11D48);

class QuizSessionScreen extends StatelessWidget {
  const QuizSessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<QuizProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: quiz.isFinished || quiz.current == null
                ? _ResultView(quiz: quiz)
                : _QuestionView(key: ValueKey('q${quiz.index}'), quiz: quiz),
          ),
        ),
      ),
    );
  }
}

class _QuestionView extends StatefulWidget {
  const _QuestionView({super.key, required this.quiz});

  final QuizProvider quiz;

  @override
  State<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<_QuestionView> {
  final TextEditingController _controller = TextEditingController();

  QuizProvider get quiz => widget.quiz;
  QuizQuestion get question => quiz.current!;

  String get _language =>
      context.read<DeckProvider>().deckById(question.word.deckId)?.language ?? 'en-US';

  @override
  void initState() {
    super.initState();
    if (question.mode == QuizMode.typeByAudio) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _speak() {
    if (!mounted) return;
    context.read<TtsService>().speak(question.word.word, language: _language);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final q = question;
    final answer = quiz.currentAnswer;
    final isLast = quiz.index == quiz.questions.length - 1;
    final vi = context.watch<LocaleProvider>().isVietnamese;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 20, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: context.tr('Thoát', 'Quit'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Text(
                  context.tr(
                    'Câu ${quiz.index + 1}/${quiz.questions.length}',
                    'Question ${quiz.index + 1}/${quiz.questions.length}',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (quiz.index + (answer != null ? 1 : 0)) / quiz.questions.length,
              minHeight: 8,
              backgroundColor: scheme.primaryContainer,
              valueColor: AlwaysStoppedAnimation(scheme.primary),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              _PromptCard(q: q, vi: vi, onSpeak: _speak),
              const SizedBox(height: 16),
              if (q.mode == QuizMode.matching)
                _MatchingBoard(
                  key: ValueKey('m${quiz.index}'),
                  pairs: q.pairs,
                  locked: answer != null,
                  onDone: (wrongIds) => quiz.submitMatching(wrongIds: wrongIds),
                )
              else if (q.mode.isTyping)
                _typingInput(answer)
              else
                for (var i = 0; i < q.options.length; i++)
                  _OptionTile(
                    letter: String.fromCharCode(65 + i),
                    text: q.options[i],
                    state: _optionState(q.options[i], answer),
                    onTap: answer == null ? () => quiz.submit(q.options[i]) : null,
                  ),
              if (answer != null) ...[
                const SizedBox(height: 8),
                _Feedback(answer: answer),
              ],
            ],
          ),
        ),
        if (answer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: FilledButton(
              onPressed: quiz.next,
              child: Text(
                isLast
                    ? context.tr('Xem kết quả', 'See results')
                    : context.tr('Câu tiếp theo', 'Next question'),
              ),
            ),
          ),
      ],
    );
  }

  _OptState _optionState(String option, QuizAnswerRecord? answer) {
    if (answer == null) return _OptState.idle;
    final isCorrect = option.trim().toLowerCase() == question.correct.trim().toLowerCase();
    if (isCorrect) return _OptState.correct;
    if (answer.given == option) return _OptState.wrong;
    return _OptState.dim;
  }

  Widget _typingInput(QuizAnswerRecord? answer) {
    return Column(
      children: [
        TextField(
          controller: _controller,
          enabled: answer == null,
          autofocus: true,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => answer == null ? quiz.submit(v) : null,
          decoration: InputDecoration(
            hintText: context.tr('Nhập câu trả lời', 'Type your answer'),
            contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          ),
        ),
        const SizedBox(height: 12),
        if (answer == null)
          FilledButton(
            onPressed: () => quiz.submit(_controller.text),
            child: Text(context.tr('Kiểm tra', 'Check')),
          ),
      ],
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.q, required this.vi, required this.onSpeak});

  final QuizQuestion q;
  final bool vi;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    String hint;
    switch (q.mode) {
      case QuizMode.chooseMeaning:
        hint = context.tr('Nghĩa của từ', 'What does this word mean?');
      case QuizMode.chooseWord:
        hint = context.tr('Từ nào có nghĩa', 'Which word means');
      case QuizMode.typeWord:
        hint = context.tr('Điền từ có nghĩa', 'Fill in the word meaning');
      case QuizMode.typeByAudio:
        hint = context.tr('Nghe và gõ lại từ', 'Listen and type the word');
      case QuizMode.matching:
        hint = context.tr('Ghép mỗi từ với nghĩa của nó', 'Match each word with its meaning');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        children: [
          Text(
            (vi ? q.mode.label : q.mode.labelEn).toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(hint, style: TextStyle(color: scheme.onSurfaceVariant)),
          if (q.mode == QuizMode.typeByAudio) ...[
            const SizedBox(height: 14),
            Material(
              color: scheme.primaryContainer,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSpeak,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Icon(Icons.volume_up_rounded, color: scheme.primary, size: 30),
                ),
              ),
            ),
          ] else if (q.mode != QuizMode.matching) ...[
            const SizedBox(height: 8),
            Text(
              q.prompt,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28),
            ),
            if (q.mode == QuizMode.chooseMeaning && q.word.phonetic.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  q.word.phonetic,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

enum _OptState { idle, correct, wrong, dim }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color border = scheme.outline;
    Color bg = scheme.surfaceContainerLowest;
    Color badge = scheme.primaryContainer;
    Color badgeText = scheme.primary;
    IconData? trailing;
    Color? trailingColor;
    var opacity = 1.0;

    switch (state) {
      case _OptState.correct:
        border = _okColor;
        bg = _okColor.withValues(alpha: 0.10);
        badge = _okColor;
        badgeText = Colors.white;
        trailing = Icons.check_circle_rounded;
        trailingColor = _okColor;
      case _OptState.wrong:
        border = _badColor;
        bg = _badColor.withValues(alpha: 0.08);
        badge = _badColor;
        badgeText = Colors.white;
        trailing = Icons.cancel_rounded;
        trailingColor = _badColor;
      case _OptState.dim:
        opacity = 0.55;
      case _OptState.idle:
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: opacity,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: border, width: state == _OptState.idle ? 1 : 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badge,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      letter,
                      style: TextStyle(fontWeight: FontWeight.w800, color: badgeText),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                  if (trailing != null) Icon(trailing, color: trailingColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.answer});

  final QuizAnswerRecord answer;

  @override
  Widget build(BuildContext context) {
    final ok = answer.isCorrect;
    final color = ok ? _okColor : _badColor;
    final isMatching = answer.question.mode == QuizMode.matching;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok
                  ? context.tr('Chính xác!', 'Correct!')
                  : isMatching
                      ? context.tr('Có cặp ghép sai. Lần sau cố gắng hơn nhé.',
                          'Some pairs were wrong. Try again next time.')
                      : context.tr(
                          'Chưa đúng. Đáp án: ${answer.question.correct}',
                          'Not quite. Answer: ${answer.question.correct}',
                        ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bảng ghép cặp: chạm một từ ở cột trái rồi chạm nghĩa tương ứng ở cột phải.
class _MatchingBoard extends StatefulWidget {
  const _MatchingBoard({
    super.key,
    required this.pairs,
    required this.locked,
    required this.onDone,
  });

  final List<Word> pairs;
  final bool locked;
  final void Function(Set<int> wrongIds) onDone;

  @override
  State<_MatchingBoard> createState() => _MatchingBoardState();
}

class _MatchingBoardState extends State<_MatchingBoard> {
  late final List<Word> _right;
  final Set<int> _matched = {};
  int? _selected;
  int? _flashRight;
  final Set<int> _wrongIds = {};
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _right = [...widget.pairs]..shuffle();
  }

  void _tapLeft(int i) {
    if (widget.locked || _matched.contains(widget.pairs[i].id)) return;
    setState(() {
      _selected = i;
      _flashRight = null;
    });
  }

  Future<void> _tapRight(int j) async {
    final sel = _selected;
    if (widget.locked || sel == null) return;
    final right = _right[j];
    if (_matched.contains(right.id)) return;

    if (widget.pairs[sel].id == right.id) {
      setState(() {
        _matched.add(right.id!);
        _selected = null;
      });
      if (_matched.length == widget.pairs.length && !_reported) {
        _reported = true;
        widget.onDone(_wrongIds);
      }
    } else {
      setState(() {
        _wrongIds.addAll([widget.pairs[sel].id!, right.id!]);
        _flashRight = j;
      });
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted) setState(() => _flashRight = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget cell({
      required String text,
      required bool matched,
      required bool selected,
      required bool wrong,
      required VoidCallback onTap,
    }) {
      final border = matched
          ? _okColor
          : wrong
              ? _badColor
              : selected
                  ? scheme.primary
                  : scheme.outline;
      final bg = matched
          ? _okColor.withValues(alpha: 0.12)
          : selected
              ? scheme.primaryContainer
              : scheme.surfaceContainerLowest;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border, width: (selected || matched || wrong) ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: matched ? null : onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              alignment: Alignment.center,
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: matched ? _okColor : null,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < widget.pairs.length; i++)
                cell(
                  text: widget.pairs[i].word,
                  matched: _matched.contains(widget.pairs[i].id),
                  selected: _selected == i,
                  wrong: false,
                  onTap: () => _tapLeft(i),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              for (var j = 0; j < _right.length; j++)
                cell(
                  text: _right[j].meaning,
                  matched: _matched.contains(_right[j].id),
                  selected: false,
                  wrong: _flashRight == j,
                  onTap: () => _tapRight(j),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.quiz});

  final QuizProvider quiz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = quiz.result;
    final percent = result?.percent.round() ?? 0;
    final correct = result?.correct ?? 0;
    final total = result?.total ?? 0;

    final headline = percent >= 80
        ? context.tr('Tuyệt vời!', 'Great job!')
        : percent >= 50
            ? context.tr('Khá lắm!', 'Nice work!')
            : context.tr('Cố gắng thêm nhé!', 'Keep practicing!');

    Widget stat(String label, int n, Color color) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Text('$n',
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 24, color: color)),
                  Text(label,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CircularProgressIndicator(
                    value: percent / 100,
                    strokeWidth: 12,
                    backgroundColor: scheme.primaryContainer,
                    valueColor: AlwaysStoppedAnimation(scheme.primary),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text('$percent%',
                    style: theme.textTheme.headlineSmall?.copyWith(fontSize: 34)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(headline, style: theme.textTheme.titleLarge?.copyWith(fontSize: 22)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            context.tr('Đúng $correct/$total câu', '$correct of $total correct'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            stat(context.tr('Đúng', 'Correct'), correct, _okColor),
            const SizedBox(width: 12),
            stat(context.tr('Sai', 'Incorrect'), total - correct, _badColor),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('Xong', 'Done')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => quiz.start(),
                child: Text(context.tr('Làm lại', 'Try again')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(context.tr('Chi tiết', 'Review answers'),
            style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final a in quiz.answers)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                a.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: a.isCorrect ? _okColor : _badColor,
              ),
              title: Text(
                a.question.mode == QuizMode.matching
                    ? a.question.pairs.map((w) => w.word).join(', ')
                    : a.question.word.word,
              ),
              subtitle: a.question.mode == QuizMode.matching
                  ? Text(a.isCorrect
                      ? context.tr('Ghép đúng hết', 'All pairs matched')
                      : context.tr('Có cặp ghép sai', 'Some pairs were wrong'))
                  : Text(
                      a.isCorrect
                          ? context.tr('Đáp án: ${a.question.correct}',
                              'Answer: ${a.question.correct}')
                          : context.tr(
                              'Bạn chọn: ${a.given.isEmpty ? '(bỏ trống)' : a.given}\nĐáp án: ${a.question.correct}',
                              'Your answer: ${a.given.isEmpty ? '(empty)' : a.given}\nAnswer: ${a.question.correct}',
                            ),
                    ),
              isThreeLine: !a.isCorrect && a.question.mode != QuizMode.matching,
            ),
          ),
      ],
    );
  }
}
