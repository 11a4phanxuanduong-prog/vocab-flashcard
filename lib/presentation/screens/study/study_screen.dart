import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../providers/deck_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/study_provider.dart';
import '../../widgets/feature_placeholder.dart';

class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyProvider>();
    context.watch<SettingsProvider>(); // cập nhật khi đổi mục tiêu mỗi ngày
    final decks = context.watch<DeckProvider>().decks;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Học Flashcard')),
      body: study.isLoading
          ? const Center(child: CircularProgressIndicator())
          : study.error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FeaturePlaceholder(
                        icon: Icons.error_outline,
                        title: 'Có lỗi xảy ra',
                        description: study.error!,
                      ),
                      FilledButton(
                        onPressed: study.refresh,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppConstants.maxContentWidth,
                    ),
                    child: ListView(
                      padding: const EdgeInsets.all(AppConstants.pagePadding),
                      children: [
                        Text('Chọn bộ từ', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Tất cả'),
                              selected: study.deckId == null,
                              onSelected: (_) => study.selectDeck(null),
                            ),
                            for (final d in decks)
                              ChoiceChip(
                                label: Text(d.fullName),
                                selected: study.deckId == d.id,
                                onSelected: (_) => study.selectDeck(d.id),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _GoalCard(study: study),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _CountTile(
                                icon: Icons.replay,
                                label: 'Cần ôn lại',
                                value: study.dueCount,
                                color: theme.colorScheme.tertiary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _CountTile(
                                icon: Icons.fiber_new,
                                label: 'Từ mới',
                                value: study.newCount,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (study.totalToStudy == 0)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                'Hôm nay không còn từ nào cần học. '
                                'Hãy quay lại vào ngày mai hoặc thêm từ mới nhé!',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () => _start(context, study),
                            icon: const Icon(Icons.play_arrow),
                            label: Text('Bắt đầu học (${study.totalToStudy} thẻ)'),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Future<void> _start(BuildContext context, StudyProvider study) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await study.startSession();
    if (ok) {
      navigator.pushNamed(AppRoutes.studySession);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(study.sessionError ?? 'Không có thẻ nào để học.')),
      );
    }
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.study});

  final StudyProvider study;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = study.goal;
    final progress = goal == 0 ? 0.0 : (study.todayCount / goal).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mục tiêu hôm nay', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              '${study.todayCount} / $goal từ',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: progress, minHeight: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text('$value', style: theme.textTheme.headlineMedium),
            Text(label, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
