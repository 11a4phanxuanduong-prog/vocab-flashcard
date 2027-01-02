import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/stats_calculator.dart';
import '../../providers/settings_provider.dart';
import '../../providers/stats_provider.dart';
import '../../widgets/charts/ring_pie_chart.dart';
import '../../widgets/charts/simple_chart.dart';
import '../../widgets/feature_placeholder.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsProvider>();
    context.watch<SettingsProvider>(); // cập nhật khi đổi mục tiêu mỗi ngày
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Thống kê', 'Statistics'))),
      body: stats.isLoading
          ? const Center(child: CircularProgressIndicator())
          : stats.error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FeaturePlaceholder(
                        icon: Icons.error_outline,
                        title: context.tr('Có lỗi xảy ra', 'Something went wrong'),
                        description: stats.error!,
                      ),
                      FilledButton(onPressed: stats.load, child: Text(context.tr('Thử lại', 'Try again'))),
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
                        Row(
                          children: [
                            Expanded(child: _StreakCard(streak: stats.streak)),
                            const SizedBox(width: 12),
                            Expanded(child: _GoalCard(stats: stats)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(context.tr('Số từ đã học', 'Words studied'), style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SegmentedButton<StatsPeriod>(
                                showSelectedIcon: false,
                                segments: [
                                  ButtonSegment(
                                    value: StatsPeriod.day,
                                    label: Text(context.tr('Ngày', 'Day')),
                                  ),
                                  ButtonSegment(
                                    value: StatsPeriod.week,
                                    label: Text(context.tr('Tuần', 'Week')),
                                  ),
                                  ButtonSegment(
                                    value: StatsPeriod.month,
                                    label: Text(context.tr('Tháng', 'Month')),
                                  ),
                                ],
                                selected: {stats.period},
                                onSelectionChanged: (s) => stats.setPeriod(s.first),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SegmentedButton<bool>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                    value: false, icon: Icon(Icons.bar_chart)),
                                ButtonSegment(
                                    value: true, icon: Icon(Icons.show_chart)),
                              ],
                              selected: {stats.lineChart},
                              onSelectionChanged: (s) => stats.setLineChart(s.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
                            child: stats.hasAnyStudy
                                ? SimpleChart(
                                    buckets: stats.buckets(
                                      english: Localizations.localeOf(context).languageCode == 'en',
                                    ),
                                    isLine: stats.lineChart,
                                  )
                                : SizedBox(
                                    height: 160,
                                    child: Center(
                                      child: Text(
                                        context.tr('Chưa có dữ liệu học.\nHãy học flashcard hoặc làm quiz để xem biểu đồ.', 'No study data yet.\nStudy flashcards or take a quiz to see the chart.'),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(context.tr('Tỉ lệ mức độ thuộc', 'Mastery'), style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: RingPieChart(
                              slices: [
                                PieSlice(
                                  label: context.tr('Đã thuộc', 'Mastered'),
                                  value: stats.mastery[2],
                                  color: theme.colorScheme.primary,
                                ),
                                PieSlice(
                                  label: context.tr('Đang học', 'Learning'),
                                  value: stats.mastery[1],
                                  color: theme.colorScheme.tertiary,
                                ),
                                PieSlice(
                                  label: context.tr('Chưa học', 'New'),
                                  value: stats.mastery[0],
                                  color: theme.colorScheme.outline,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.local_fire_department,
                color: streak > 0 ? Colors.deepOrange : theme.colorScheme.outline),
            const SizedBox(height: 8),
            Text(context.tr('$streak ngày', streak == 1 ? '1 day' : '$streak days'), style: theme.textTheme.headlineSmall),
            Text(context.tr('Chuỗi liên tiếp', 'Current streak')),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.stats});

  final StatsProvider stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = stats.todayCount >= stats.goal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(done ? Icons.check_circle : Icons.flag,
                color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text('${stats.todayCount}/${stats.goal}',
                style: theme.textTheme.headlineSmall),
            Text(context.tr('Mục tiêu hôm nay', 'Today\'s goal')),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: stats.goalProgress, minHeight: 6),
            ),
          ],
        ),
      ),
    );
  }
}
