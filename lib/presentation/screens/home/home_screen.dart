import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../providers/auth_provider.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/study_provider.dart';
import '../main/main_shell.dart';

/// Trang chủ: lời chào, chuỗi ngày học, mục tiêu hôm nay, số liệu và nút học tiếp.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: const [
                _Header(),
                SizedBox(height: 18),
                _StreakCard(),
                SizedBox(height: 14),
                _GoalCard(),
                SizedBox(height: 14),
                _TodayCard(),
                SizedBox(height: 22),
                _YourLearning(),
                SizedBox(height: 22),
                _ContinueCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final study = context.watch<StudyProvider>();

    final name = settings.displayName.isNotEmpty
        ? settings.displayName
        : (auth.user?.displayName ?? '');
    final first = name.trim().isEmpty ? '' : name.trim().split(' ').last;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? context.tr('Chào buổi sáng', 'Good morning')
        : hour < 18
            ? context.tr('Chào buổi chiều', 'Good afternoon')
            : context.tr('Chào buổi tối', 'Good evening');

    final avatar = settings.avatarPath;
    final hasAvatar = avatar != null && File(avatar).existsSync();

    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: theme.colorScheme.primaryContainer,
          backgroundImage: hasAvatar ? FileImage(File(avatar)) : null,
          child: hasAvatar
              ? null
              : first.isEmpty
                  ? Icon(Icons.person_rounded, color: theme.colorScheme.primary)
                  : Text(
                  first.characters.first.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                    fontSize: 18,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('CHÀO MỪNG TRỞ LẠI', 'WELCOME BACK'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: theme.colorScheme.primary,
                ),
              ),
              Text(
                first.isEmpty ? '$greeting!' : '$greeting, $first!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 21),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton.outlined(
              tooltip: context.tr('Từ cần ôn', 'Words to review'),
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.review),
              icon: const Icon(Icons.notifications_none_rounded),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surfaceContainerLowest,
                side: BorderSide(color: theme.colorScheme.outline),
                minimumSize: const Size(46, 46),
              ),
            ),
            if (study.dueCount > 0)
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.colorScheme.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.watch<StatsProvider>();
    final streak = stats.streak;
    final studied = stats.studiedToday;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final letters = context.watch<LocaleProvider>().isVietnamese
        ? const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    const onPrimary = Colors.white;
    final soft = Colors.white.withValues(alpha: 0.82);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department_outlined, color: onPrimary, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Chuỗi $streak ngày', '$streak Days Streak'),
                      style: const TextStyle(
                        color: onPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      streak > 0
                          ? context.tr('Bạn đang rất tốt!', "You're on a roll!")
                          : context.tr('Hãy bắt đầu chuỗi hôm nay', 'Start your streak today'),
                      style: TextStyle(color: soft, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Flexible(
                  // Màn hình hẹp (320 px) không đủ chỗ cho bảy chấm cỡ thường.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _DayDot(
                      letter: letters[i],
                      state: _stateOf(monday.add(Duration(days: i)), today, stats),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            studied
                ? context.tr('HÔM NAY • HOÀN THÀNH', 'TODAY • COMPLETED')
                : context.tr('HÔM NAY • CHƯA HỌC', 'TODAY • NOT YET'),
            style: TextStyle(
              color: soft,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            studied
                ? context.tr(
                    'Cố lên! Bạn đang tạo một thói quen tốt.',
                    "Keep going! You're building a great habit.",
                  )
                : context.tr(
                    'Học một bài hôm nay để giữ chuỗi.',
                    'Study one lesson today to keep your streak.',
                  ),
            style: const TextStyle(color: onPrimary, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  _DayState _stateOf(DateTime day, DateTime today, StatsProvider stats) {
    if (stats.studiedOn(day)) return _DayState.done;
    if (day == today) return _DayState.today;
    return _DayState.idle;
  }
}

enum _DayState { done, today, idle }

class _DayDot extends StatelessWidget {
  const _DayDot({required this.letter, required this.state});

  final String letter;
  final _DayState state;

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.8);
    final Widget inner;
    switch (state) {
      case _DayState.done:
        inner = Icon(Icons.check_rounded, size: 18, color: Theme.of(context).colorScheme.primary);
      case _DayState.today:
        inner = Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
          ),
        );
      case _DayState.idle:
        inner = Text(
          letter,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
        );
    }

    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: state == _DayState.idle
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.white,
            shape: BoxShape.circle,
          ),
          child: inner,
        ),
        const SizedBox(height: 6),
        Text(letter, style: TextStyle(color: soft, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.watch<StatsProvider>();
    final percent = (stats.goalProgress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Mục tiêu học hôm nay', 'Daily learning goal'),
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                      '${stats.todayCount} / ${stats.goal} từ đã học',
                      '${stats.todayCount} / ${stats.goal} words completed',
                    ),
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                Text(
                  '$percent%',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Bar(value: stats.goalProgress),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 8,
        backgroundColor: scheme.primaryContainer,
        valueColor: AlwaysStoppedAnimation(scheme.primary),
      ),
    );
  }
}

/// Phiên "Học hôm nay": gộp từ đến hạn và từ mới theo mục tiêu ngày.
class _TodayCard extends StatelessWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    context.watch<SettingsProvider>(); // số từ mới đổi theo mục tiêu ngày
    final study = context.watch<StudyProvider>();
    final due = study.dueCount;
    final fresh = study.newCount;
    final waiting = study.isLoading || (study.isPreparing && study.totalToStudy == 0);
    final done = !waiting && study.totalToStudy == 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Học hôm nay', "Today's session"),
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    waiting
                        ? context.tr('Đang chuẩn bị bộ từ...', 'Preparing your words...')
                        : done
                            ? context.tr('Đã xong phần của hôm nay', 'All done for today')
                            : context.tr(
                                '$due từ đến hạn • $fresh từ mới',
                                '$due due • $fresh new',
                              ),
                    style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (done)
              Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary, size: 30)
            else
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(96, 46)),
                onPressed: waiting
                    ? null
                    : () => Navigator.of(context).pushNamed(
                          AppRoutes.flashcard,
                          arguments: FlashcardArgs(
                            title: context.tr('Học hôm nay', "Today's session"),
                            mode: FlashcardMode.today,
                          ),
                        ),
                child: Text(context.tr('Bắt đầu', 'Start')),
              ),
          ],
        ),
      ),
    );
  }
}

class _YourLearning extends StatelessWidget {
  const _YourLearning();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.watch<StatsProvider>();
    final study = context.watch<StudyProvider>();
    final total = stats.totalWords;
    final mastered = stats.mastery.length > 2 ? stats.mastery[2] : 0;
    final progress = total == 0 ? 0 : (mastered * 100 / total).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Việc học của bạn', 'Your learning'),
          style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Stat(
                value: '$total',
                label: context.tr('Tổng số từ', 'Total words'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Stat(
                value: '${study.dueCount}',
                label: context.tr('Cần ôn', 'To review'),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.review),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Stat(
                value: '$progress%',
                label: context.tr('Tiến độ', 'Progress'),
                onTap: () => MainShell.goTo(context, MainShell.stats),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.onTap});

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: theme.textTheme.titleLarge?.copyWith(fontSize: 22)),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final study = context.watch<StudyProvider>();
    final decks = context.watch<DeckProvider>();
    final cont = study.continueLesson;
    final deck = cont == null ? null : decks.deckById(cont.deckId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Tiếp tục học', 'Continue learning'),
          style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: cont == null || deck == null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      study.isLoading || study.isPreparing
                          ? context.tr('Đang tải...', 'Loading...')
                          : context.tr(
                              'Bạn đã học hết các từ hiện có. Hãy ôn lại những từ đến hạn.',
                              'You have studied every word. Review the ones that are due.',
                            ),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pushNamed(AppRoutes.review),
                      child: Text(context.tr('Ôn tập', 'Review')),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('CHỦ ĐỀ HIỆN TẠI', 'CURRENT CATEGORY'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cont.topic,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(
                        '${cont.studied} / ${cont.total} từ • ${(cont.progress * 100).round()}%',
                        '${cont.studied} of ${cont.total} words • ${(cont.progress * 100).round()}%',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: cont.progress,
                              minHeight: 8,
                              backgroundColor: theme.colorScheme.surface,
                              valueColor: AlwaysStoppedAnimation(theme.colorScheme.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(110, 46),
                          ),
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.flashcard,
                            arguments: FlashcardArgs(title: deck.title, deck: deck),
                          ),
                          child: Text(context.tr('Tiếp tục', 'Continue')),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
