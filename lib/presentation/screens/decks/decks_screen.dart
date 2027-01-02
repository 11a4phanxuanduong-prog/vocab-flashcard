import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/deck.dart';
import '../../../data/models/word.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/study_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/feature_placeholder.dart';
import '../../widgets/search_field.dart';

class DecksScreen extends StatelessWidget {
  const DecksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeckProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  context.tr('Học', 'Learn'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 28),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.pagePadding,
                8,
                AppConstants.pagePadding,
                8,
              ),
              child: SearchField(
                hint: context.tr('Tìm bộ từ hoặc từ vựng...', 'Search decks or words...'),
                onChanged: provider.setQuery,
              ),
            ),
            Expanded(child: _Content(provider: provider)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(
          AppRoutes.deckForm,
          arguments: const DeckFormArgs(),
        ),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Thêm bộ từ', 'New deck')),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.provider});

  final DeckProvider provider;

  @override
  Widget build(BuildContext context) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FeaturePlaceholder(
            icon: Icons.error_outline,
            title: context.tr('Có lỗi xảy ra', 'Something went wrong'),
            description: provider.error!,
          ),
          FilledButton(onPressed: provider.retry, child: Text(context.tr('Thử lại', 'Try again'))),
        ],
      );
    }

    final decks = provider.decks;
    final words = provider.matchedWords;

    if (decks.isEmpty && words.isEmpty) {
      final searching = provider.query.trim().isNotEmpty;
      return FeaturePlaceholder(
        icon: searching ? Icons.search_off : Icons.collections_bookmark,
        title: searching ? context.tr('Không tìm thấy kết quả', 'No results') : context.tr('Chưa có bộ từ nào', 'No decks yet'),
        description: searching
            ? context.tr('Hãy thử từ khóa khác.', 'Try another keyword.')
            : context.tr('Bấm "Thêm bộ từ" để tạo bộ từ đầu tiên.', 'Tap "Add deck" to create your first deck.'),
      );
    }

    final searching = provider.query.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.pagePadding,
        0,
        AppConstants.pagePadding,
        88, // chừa chỗ cho nút nổi
      ),
      children: [
        if (!searching) const _ActionCards(),
        for (final deck in provider.ungroupedDecks) _DeckCard(deck: deck),
        for (final g in provider.groups) _GroupTile(group: g, expanded: searching),
        if (words.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(context.tr('Từ vựng khớp', 'Matching words'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final w in words) _MatchedWordTile(word: w),
        ],
      ],
    );
  }
}

/// Hai lối tắt đầu màn Học: Ôn tập (từ đến hạn) và Quiz.
class _ActionCards extends StatelessWidget {
  const _ActionCards();

  @override
  Widget build(BuildContext context) {
    final due = context.watch<StudyProvider>().dueCount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        children: [
          Expanded(
            child: _ActionCard(
              icon: Icons.replay_rounded,
              title: context.tr('Ôn tập', 'Review'),
              subtitle: context.tr('$due từ đến hạn', '$due words due'),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.review),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionCard(
              icon: Icons.quiz_outlined,
              title: 'Quiz',
              subtitle: context.tr('Kiểm tra nhanh', 'Quick test'),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.quiz),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium?.copyWith(fontSize: 15)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nhóm lớn (ví dụ "Từ vựng A1") gập/mở được; bên trong là các chủ đề, mỗi chủ đề gồm các bài.
class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.expanded});

  final DeckGroup group;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final lessons = group.decks.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // Khóa theo trạng thái tìm kiếm để nhóm tự mở khi có kết quả khớp.
        key: PageStorageKey('${group.name}|$expanded'),
        initiallyExpanded: expanded,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
        title: Text(group.name),
        subtitle: Text(context.tr('${group.topics.length} chủ đề • $lessons bài • ${group.wordCount} từ', '${group.topics.length} topics • $lessons lessons • ${group.wordCount} words')),
        childrenPadding: const EdgeInsets.only(left: 8, right: 8, bottom: 4),
        children: [
          for (final t in group.topics)
            _TopicTile(topic: t, groupName: group.name, expanded: expanded),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.topic, required this.groupName, required this.expanded});

  final DeckTopic topic;
  final String groupName;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    // Bộ do người dùng tạo trong nhóm cũ (không có chủ đề) hiện thẳng như các bài.
    final title = topic.name.isEmpty ? context.tr('Bộ từ', 'Decks') : topic.name;
    return ExpansionTile(
      key: PageStorageKey('$groupName|${topic.name}|$expanded'),
      initiallyExpanded: expanded,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(title),
      subtitle: Text(context.tr('${topic.decks.length} bài • ${topic.wordCount} từ', '${topic.decks.length} lessons • ${topic.wordCount} words')),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedAlignment: Alignment.centerLeft,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in topic.decks)
              ActionChip(
                avatar: const Icon(Icons.style, size: 18),
                label: Text(context.tr('${d.name} · ${d.wordCount} từ', '${d.name} · ${d.wordCount} words')),
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.flashcard,
                  arguments: FlashcardArgs(title: d.title, deck: d),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.deckColor(deck.colorIndex);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        // Bộ còn trống thì mở danh sách từ để thêm, vì chưa có thẻ nào để học.
        onTap: () => deck.wordCount == 0
            ? Navigator.of(context).pushNamed(
                AppRoutes.deckDetail,
                arguments: DeckDetailArgs(deck),
              )
            : Navigator.of(context).pushNamed(
                AppRoutes.flashcard,
                arguments: FlashcardArgs(title: deck.title, deck: deck),
              ),
        leading: CircleAvatar(
          backgroundColor: color,
          child: const Icon(Icons.style, color: Colors.white),
        ),
        title: Text(deck.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            context.tr('${deck.wordCount} từ', '${deck.wordCount} words'),
            AppConstants.languageLabel(deck.language),
            if (deck.description.isNotEmpty) deck.description,
          ].join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _onMenu(context, value),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'words',
              child: Text(context.tr('Xem và sửa danh sách từ', 'View and edit words')),
            ),
            PopupMenuItem(value: 'edit', child: Text(context.tr('Sửa', 'Edit'))),
            PopupMenuItem(value: 'delete', child: Text(context.tr('Xóa', 'Delete'))),
          ],
        ),
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    final provider = context.read<DeckProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final tr = messenger.context.tr;

    if (value == 'words') {
      Navigator.of(context).pushNamed(
        AppRoutes.deckDetail,
        arguments: DeckDetailArgs(deck),
      );
      return;
    }

    if (value == 'edit') {
      Navigator.of(context).pushNamed(
        AppRoutes.deckForm,
        arguments: DeckFormArgs(deck: deck),
      );
      return;
    }

    final ok = await showConfirmDialog(
      context,
      title: context.tr('Xóa bộ từ?', 'Delete deck?'),
      message:
          context.tr('Bộ "${deck.name}" và ${deck.wordCount} từ bên trong sẽ bị xóa vĩnh viễn.', 'Deck "${deck.name}" and its ${deck.wordCount} words will be permanently deleted.'),
    );
    if (!ok) return;

    final success = await provider.deleteDeck(deck);
    messenger.showSnackBar(
      SnackBar(
        content: Text(success ? tr('Đã xóa bộ từ', 'Deck deleted') : tr('Không xóa được, thử lại sau', 'Could not delete, try again later')),
      ),
    );
  }
}

class _MatchedWordTile extends StatelessWidget {
  const _MatchedWordTile({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<DeckProvider>();
    final deck = provider.deckById(word.deckId);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(word.word),
      subtitle: Text(
        context.tr('${word.meaning}\nBộ: ${provider.deckName(word.deckId)}', '${word.meaning}\nDeck: ${provider.deckName(word.deckId)}'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: true,
      onTap: deck == null
          ? null
          : () => Navigator.of(context).pushNamed(
                AppRoutes.deckDetail,
                arguments: DeckDetailArgs(deck, initialQuery: word.word),
              ),
    );
  }
}
