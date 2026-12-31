import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../data/models/deck.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/deck_provider.dart';
import '../../providers/progress_tracker.dart';
import '../../providers/word_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/feature_placeholder.dart';
import '../../widgets/search_field.dart';

/// Chi tiết một bộ từ: danh sách từ, tìm kiếm, lọc, phát âm, yêu thích, sửa/xóa.
class DeckDetailScreen extends StatelessWidget {
  const DeckDetailScreen({
    super.key,
    required this.deck,
    this.initialQuery = '',
  });

  final Deck deck;
  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    final deckProvider = context.read<DeckProvider>();
    final tracker = context.read<ProgressTracker>();

    return ChangeNotifierProvider<WordProvider>(
      create: (ctx) => WordProvider(
        ctx.read<WordRepository>(),
        deck.id!,
        initialQuery: initialQuery,
        onChanged: () {
          deckProvider.load();
          tracker.bump();
        },
      )..load(),
      child: _DeckDetailView(deck: deck, initialQuery: initialQuery),
    );
  }
}

class _DeckDetailView extends StatelessWidget {
  const _DeckDetailView({required this.deck, required this.initialQuery});

  final Deck deck;
  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WordProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(deck.fullName)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.pagePadding,
              8,
              AppConstants.pagePadding,
              4,
            ),
            child: SearchField(
              hint: context.tr('Tìm từ hoặc nghĩa...', 'Search words or meanings...'),
              initialValue: initialQuery,
              onChanged: provider.setQuery,
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.pagePadding,
                vertical: 8,
              ),
              children: [
                _chip(context.tr('Tất cả', 'All'), provider.mastery == null,
                    () => provider.setMastery(null)),
                for (final m in MasteryLevel.all)
                  _chip(
                      context.tr(MasteryLevel.label(m), const ['New', 'Learning', 'Mastered'][m]), provider.mastery == m,
                      () => provider.setMastery(m)),
                FilterChip(
                  avatar: const Icon(Icons.favorite, size: 18),
                  label: Text(context.tr('Yêu thích', 'Favorites')),
                  selected: provider.favoriteOnly,
                  onSelected: (_) => provider.toggleFavoriteOnly(),
                ),
              ],
            ),
          ),
          Expanded(child: _WordList(deck: deck, provider: provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openWordForm(context, deck),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Thêm từ', 'Add word')),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _WordList extends StatelessWidget {
  const _WordList({required this.deck, required this.provider});

  final Deck deck;
  final WordProvider provider;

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

    if (provider.words.isEmpty) {
      return FeaturePlaceholder(
        icon: provider.hasFilter ? Icons.search_off : Icons.menu_book,
        title: provider.hasFilter ? context.tr('Không có từ phù hợp', 'No matching words') : context.tr('Bộ từ còn trống', 'This deck is empty'),
        description: provider.hasFilter
            ? context.tr('Hãy thử đổi từ khóa hoặc bộ lọc.', 'Try another keyword or filter.')
            : context.tr('Bấm "Thêm từ" để thêm từ vựng đầu tiên.', 'Tap "Add word" to add the first word.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: provider.words.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) =>
          _WordTile(deck: deck, word: provider.words[i]),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.deck, required this.word});

  final Deck deck;
  final Word word;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<WordProvider>();

    return ListTile(
      onTap: () => _openWordForm(context, deck, word: word),
      title: Row(
        children: [
          Flexible(
            child: Text(
              word.word,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (word.phonetic.isNotEmpty) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                word.phonetic,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        [
          if (word.partOfSpeech.isNotEmpty) '(${word.partOfSpeech})',
          word.meaning,
        ].join(' '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Phát âm', 'Pronounce'),
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => _speak(context),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('Yêu thích', 'Favorites'),
            icon: Icon(
              word.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: word.isFavorite ? theme.colorScheme.error : null,
            ),
            onPressed: () => provider.toggleFavorite(word),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _onMenu(context, v),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(context.tr('Sửa', 'Edit'))),
              PopupMenuItem(value: 'delete', child: Text(context.tr('Xóa', 'Delete'))),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _speak(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final tr = messenger.context.tr;
    final ok = await context
        .read<TtsService>()
        .speak(word.word, language: deck.language);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('Thiết bị chưa hỗ trợ phát âm. Hãy cài bộ Text-to-Speech.', 'Pronunciation is not available. Please install a Text-to-Speech engine.')),
        ),
      );
    }
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    if (value == 'edit') {
      _openWordForm(context, deck, word: word);
      return;
    }

    final provider = context.read<WordProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final tr = messenger.context.tr;
    final ok = await showConfirmDialog(
      context,
      title: context.tr('Xóa từ?', 'Delete word?'),
      message: context.tr('Từ "${word.word}" sẽ bị xóa khỏi bộ.', '"${word.word}" will be removed from the deck.'),
    );
    if (!ok) return;

    final success = await provider.delete(word);
    messenger.showSnackBar(
      SnackBar(
        content: Text(success ? tr('Đã xóa từ', 'Word deleted') : tr('Không xóa được, thử lại sau', 'Could not delete, try again later')),
      ),
    );
  }
}

/// Mở form thêm/sửa từ, rồi lưu kết quả qua WordProvider.
Future<void> _openWordForm(
  BuildContext context,
  Deck deck, {
  Word? word,
}) async {
  final provider = context.read<WordProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final tr = messenger.context.tr;

  final result = await Navigator.of(context).pushNamed(
    AppRoutes.wordForm,
    arguments: WordFormArgs(deck: deck, word: word),
  );
  if (result is! Word) return;

  final ok = result.id == null
      ? await provider.add(result)
      : await provider.update(result);
  if (!ok) {
    messenger.showSnackBar(
      SnackBar(content: Text(tr('Không lưu được. Vui lòng thử lại.', 'Could not save. Please try again.'))),
    );
  }
}
