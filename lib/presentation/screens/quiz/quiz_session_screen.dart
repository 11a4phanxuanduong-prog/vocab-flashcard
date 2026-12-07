import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/quiz_models.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/deck_provider.dart';
import '../../providers/quiz_provider.dart';

class QuizSessionScreen extends StatelessWidget {
  const QuizSessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<QuizProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(quiz.isFinished ? 'Kết quả' : quiz.mode.label),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: quiz.isFinished || quiz.current == null
                ? _ResultView(quiz: quiz)
                : _QuestionView(
                    key: ValueKey('q${quiz.index}'),
                    quiz: quiz,
                  ),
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
      context.read<DeckProvider>().deckById(question.word.deckId)?.language ??
      'en-US';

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
    final q = question;
    final answer = quiz.currentAnswer;
    final isLast = quiz.index == quiz.questions.length - 1;

    return ListView(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (quiz.index + (answer != null ? 1 : 0)) / quiz.questions.length,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Câu ${quiz.index + 1}/${quiz.questions.length}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                if (q.mode == QuizMode.typeByAudio) ...[
                  Text('Nghe và gõ lại từ', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  IconButton.filled(
                    iconSize: 40,
                    icon: const Icon(Icons.volume_up),
                    onPressed: _speak,
                  ),
                ] else ...[
                  Text(
                    q.mode == QuizMode.chooseMeaning
                        ? 'Nghĩa của từ:'
                        : q.mode == QuizMode.chooseWord
                            ? 'Từ nào có nghĩa:'
                            : 'Gõ từ có nghĩa:',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q.prompt,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  if (q.mode == QuizMode.chooseMeaning && q.word.phonetic.isNotEmpty)
                    Text(q.word.phonetic, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (q.mode.isTyping)
          _typingInput(theme, answer)
        else
          for (final option in q.options) _optionButton(theme, option, answer),
        if (answer != null) ...[
          const SizedBox(height: 16),
          _Feedback(answer: answer),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: quiz.next,
            child: Text(isLast ? 'Xem kết quả' : 'Câu tiếp theo'),
          ),
        ],
      ],
    );
  }

  Widget _typingInput(ThemeData theme, QuizAnswerRecord? answer) {
    return Column(
      children: [
        TextField(
          controller: _controller,
          enabled: answer == null,
          autofocus: true,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => answer == null ? quiz.submit(v) : null,
          decoration: const InputDecoration(labelText: 'Câu trả lời'),
        ),
        const SizedBox(height: 12),
        if (answer == null)
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: () => quiz.submit(_controller.text),
              child: const Text('Kiểm tra'),
            ),
          ),
      ],
    );
  }

  Widget _optionButton(ThemeData theme, String option, QuizAnswerRecord? answer) {
    final scheme = theme.colorScheme;
    final isCorrectOption =
        option.trim().toLowerCase() == question.correct.trim().toLowerCase();
    final isChosen = answer != null && answer.given == option;

    Color? background;
    Color? foreground;
    if (answer != null) {
      if (isCorrectOption) {
        background = scheme.primaryContainer;
        foreground = scheme.onPrimaryContainer;
      } else if (isChosen) {
        background = scheme.errorContainer;
        foreground = scheme.onErrorContainer;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton(
        onPressed: answer == null ? () => quiz.submit(option) : null,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          backgroundColor: background,
          disabledBackgroundColor: background,
          disabledForegroundColor: foreground ?? scheme.onSurface.withAlpha(140),
          padding: const EdgeInsets.all(16),
        ),
        child: Text(option, style: theme.textTheme.bodyLarge),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.answer});

  final QuizAnswerRecord answer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = answer.isCorrect;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ok ? scheme.primaryContainer : scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.cancel,
              color: ok ? scheme.primary : scheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ok ? 'Chính xác!' : 'Chưa đúng. Đáp án: ${answer.question.correct}',
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.quiz});

  final QuizProvider quiz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = quiz.result;
    final percent = result?.percent.round() ?? 0;

    return ListView(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      children: [
        const SizedBox(height: 8),
        Center(
          child: Text('$percent%',
              style: theme.textTheme.displayMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ),
        Center(
          child: Text(
            'Đúng ${result?.correct ?? 0}/${result?.total ?? 0} câu',
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Xong'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => quiz.start(),
                child: const Text('Làm lại'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Chi tiết', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final a in quiz.answers)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                a.isCorrect ? Icons.check_circle : Icons.cancel,
                color: a.isCorrect
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              title: Text(a.question.word.word),
              subtitle: Text(
                a.isCorrect
                    ? 'Đáp án: ${a.question.correct}'
                    : 'Bạn chọn: ${a.given.isEmpty ? '(bỏ trống)' : a.given}\n'
                        'Đáp án: ${a.question.correct}',
              ),
              isThreeLine: !a.isCorrect,
            ),
          ),
      ],
    );
  }
}
