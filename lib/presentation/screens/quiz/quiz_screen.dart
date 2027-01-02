import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/quiz_models.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';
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
    final deckProvider = context.watch<DeckProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Kiểm tra', 'Quiz'))),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              Text(context.tr('Phạm vi', 'Scope'), style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              _ScopePicker(quiz: quiz, deckProvider: deckProvider),
              const SizedBox(height: 20),
              Text(context.tr('Dạng câu hỏi', 'Question type'), style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in QuizMode.values)
                    ChoiceChip(
                      label: Text(context.watch<LocaleProvider>().isVietnamese ? m.label : m.labelEn),
                      selected: quiz.mode == m,
                      onSelected: (_) => quiz.setMode(m),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(context.tr('Số câu', 'Number of questions'), style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in QuizProvider.countOptions)
                    ChoiceChip(
                      label: Text(context.tr('$c câu', '$c questions')),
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
                label: Text(context.tr('Bắt đầu làm bài', 'Start quiz')),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text(context.tr('Lịch sử làm bài', 'Quiz history'),
                        style: theme.textTheme.titleMedium),
                  ),
                  if (quiz.history.isNotEmpty)
                    TextButton(
                      onPressed: quiz.clearHistory,
                      child: Text(context.tr('Xóa lịch sử', 'Clear history')),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (quiz.history.isEmpty)
                Text(
                  context.tr('Chưa có bài kiểm tra nào.', 'No quizzes yet.'),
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
        title: Text('${result.deckName} • ${context.tr(result.mode.label, result.mode.labelEn)}',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          context.tr('Đúng ${result.correct}/${result.total} • ${formatDateTime(result.takenAt)}', '${result.correct}/${result.total} correct • ${formatDateTime(result.takenAt)}'),
        ),
      ),
    );
  }
}


/// Chọn phạm vi ra đề: tất cả, một nhóm cấp độ (kèm chủ đề) hoặc một bộ của người dùng.
class _ScopePicker extends StatefulWidget {
  const _ScopePicker({required this.quiz, required this.deckProvider});

  final QuizProvider quiz;
  final DeckProvider deckProvider;

  @override
  State<_ScopePicker> createState() => _ScopePickerState();
}

class _ScopePickerState extends State<_ScopePicker> {
  bool _mine = false;

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;
    final groups = widget.deckProvider.groups;
    final mine = widget.deckProvider.ungroupedDecks;
    final selectedGroup = groups.where((g) => g.name == quiz.groupName).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(context.tr('Tất cả', 'All')),
              selected: !_mine && quiz.deckId == null && quiz.groupName == null,
              onSelected: (_) {
                setState(() => _mine = false);
                quiz.setDeck(null, 'Tất cả bộ từ');
              },
            ),
            for (final g in groups)
              ChoiceChip(
                label: Text(g.name),
                selected: !_mine && quiz.groupName == g.name,
                onSelected: (_) {
                  setState(() => _mine = false);
                  quiz.setGroup(g.name);
                },
              ),
            if (mine.isNotEmpty)
              ChoiceChip(
                label: Text(context.tr('Bộ của tôi', 'My decks')),
                selected: _mine,
                onSelected: (_) {
                  setState(() => _mine = true);
                  // Chọn sẵn một bộ, nếu không quiz vẫn lấy từ theo phạm vi cũ.
                  if (!mine.any((d) => d.id == quiz.deckId)) {
                    quiz.setDeck(mine.first.id, mine.first.name);
                  }
                },
              ),
          ],
        ),
        if (selectedGroup != null) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: quiz.topic ?? '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('Chủ đề', 'Topic'),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: '', child: Text(context.tr('Tất cả chủ đề', 'All topics'))),
              for (final t in selectedGroup.topics)
                if (t.name.isNotEmpty) DropdownMenuItem(value: t.name, child: Text(t.name)),
            ],
            onChanged: (v) => quiz.setGroup(selectedGroup.name, topicName: v),
          ),
        ],
        if (_mine) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in mine)
                ChoiceChip(
                  label: Text(d.name),
                  selected: quiz.deckId == d.id,
                  onSelected: (_) => quiz.setDeck(d.id, d.name),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
