import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/quiz_models.dart';
import '../../providers/deck_provider.dart';
import '../../providers/quiz_provider.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QuizProvider>().loadHistory();
    });
  }

  Future<void> _start(QuizProvider quiz) async {
    final navigator = Navigator.of(context);
    final ok = await quiz.start();
    if (ok) navigator.pushNamed(AppRoutes.quizSession);
  }

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<QuizProvider>();
    final decks = context.watch<DeckProvider>().decks;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Kiểm tra')),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              Text('Bộ từ', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: quiz.deckId == null,
                    onSelected: (_) => quiz.setDeck(null, 'Tất cả bộ từ'),
                  ),
                  for (final d in decks)
                    ChoiceChip(
                      label: Text(d.fullName),
                      selected: quiz.deckId == d.id,
                      onSelected: (_) => quiz.setDeck(d.id, d.fullName),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Dạng câu hỏi', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in QuizMode.values)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: quiz.mode == m,
                      onSelected: (_) => quiz.setMode(m),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Số câu', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in QuizProvider.countOptions)
                    ChoiceChip(
                      label: Text('$c câu'),
                      selected: quiz.count == c,
                      onSelected: (_) => quiz.setCount(c),
                    ),
                ],
              ),
              if (quiz.setupError != null) ...[
                const SizedBox(height: 12),
                Text(
                  quiz.setupError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _start(quiz),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Bắt đầu làm bài'),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text('Lịch sử làm bài',
                        style: theme.textTheme.titleMedium),
                  ),
                  if (quiz.history.isNotEmpty)
                    TextButton(
                      onPressed: quiz.clearHistory,
                      child: const Text('Xóa lịch sử'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (quiz.history.isEmpty)
                Text(
                  'Chưa có bài kiểm tra nào.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final r in quiz.history) _HistoryTile(result: r),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.result});

  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = result.percent.round();
    final good = percent >= 70;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              good ? theme.colorScheme.primaryContainer : theme.colorScheme.errorContainer,
          child: Text('$percent%', style: const TextStyle(fontSize: 12)),
        ),
        title: Text('${result.deckName} • ${result.mode.label}',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          'Đúng ${result.correct}/${result.total} • ${formatDateTime(result.takenAt)}',
        ),
      ),
    );
  }
}
