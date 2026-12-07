import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/deck.dart';
import '../../../data/models/word.dart';
import '../../providers/deck_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/feature_placeholder.dart';
import '../../widgets/search_field.dart';

class DecksScreen extends StatelessWidget {
  const DecksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeckProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Bộ từ vựng')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.pagePadding,
              8,
              AppConstants.pagePadding,
              8,
            ),
            child: SearchField(
              hint: 'Tìm bộ từ hoặc từ vựng...',
              onChanged: provider.setQuery,
            ),
          ),
          Expanded(child: _Content(provider: provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(
          AppRoutes.deckForm,
          arguments: const DeckFormArgs(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bộ từ'),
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
            title: 'Có lỗi xảy ra',
            description: provider.error!,
          ),
          FilledButton(onPressed: provider.retry, child: const Text('Thử lại')),
        ],
      );
    }

    final decks = provider.decks;
    final words = provider.matchedWords;

    if (decks.isEmpty && words.isEmpty) {
      final searching = provider.query.trim().isNotEmpty;
      return FeaturePlaceholder(
        icon: searching ? Icons.search_off : Icons.collections_bookmark,
        title: searching ? 'Không tìm thấy kết quả' : 'Chưa có bộ từ nào',
        description: searching
            ? 'Hãy thử từ khóa khác.'
            : 'Bấm "Thêm bộ từ" để tạo bộ từ đầu tiên.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.pagePadding,
        0,
        AppConstants.pagePadding,
        88, // chừa chỗ cho nút nổi
      ),
      children: [
        for (final deck in provider.ungroupedDecks) _DeckCard(deck: deck),
        for (final g in provider.groups)
          _GroupTile(
            group: g,
            initiallyExpanded: provider.query.trim().isNotEmpty,
          ),
        if (words.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Từ vựng khớp', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final w in words) _MatchedWordTile(word: w),
        ],
      ],
    );
  }
}

/// Nhóm lớn (ví dụ "Từ vựng A1") gập/mở được, bên trong là các chủ đề nhỏ.
class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.initiallyExpanded});

  final DeckGroup group;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // Khóa theo trạng thái tìm kiếm để nhóm tự mở khi có kết quả khớp.
        key: PageStorageKey('${group.name}|$initiallyExpanded'),
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
        title: Text(group.name),
        subtitle: Text('${group.decks.length} chủ đề • ${group.wordCount} từ'),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        children: [for (final d in group.decks) _DeckCard(deck: d)],
      ),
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
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.deckDetail,
          arguments: DeckDetailArgs(deck),
        ),
        leading: CircleAvatar(
          backgroundColor: color,
          child: const Icon(Icons.style, color: Colors.white),
        ),
        title: Text(deck.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            '${deck.wordCount} từ',
            AppConstants.languageLabel(deck.language),
            if (deck.description.isNotEmpty) deck.description,
          ].join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _onMenu(context, value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Sửa')),
            PopupMenuItem(value: 'delete', child: Text('Xóa')),
          ],
        ),
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    final provider = context.read<DeckProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (value == 'edit') {
      Navigator.of(context).pushNamed(
        AppRoutes.deckForm,
        arguments: DeckFormArgs(deck: deck),
      );
      return;
    }

    final ok = await showConfirmDialog(
      context,
      title: 'Xóa bộ từ?',
      message:
          'Bộ "${deck.name}" và ${deck.wordCount} từ bên trong sẽ bị xóa vĩnh viễn.',
    );
    if (!ok) return;

    final success = await provider.deleteDeck(deck);
    messenger.showSnackBar(
      SnackBar(
        content: Text(success ? 'Đã xóa bộ từ' : 'Không xóa được, thử lại sau'),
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
        '${word.meaning}\nBộ: ${provider.deckName(word.deckId)}',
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
