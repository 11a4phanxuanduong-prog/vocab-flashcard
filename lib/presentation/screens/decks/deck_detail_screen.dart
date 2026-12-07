import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
              hint: 'Tìm từ hoặc nghĩa...',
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
                _chip('Tất cả', provider.mastery == null,
                    () => provider.setMastery(null)),
                for (final m in MasteryLevel.all)
                  _chip(MasteryLevel.label(m), provider.mastery == m,
                      () => provider.setMastery(m)),
                FilterChip(
                  avatar: const Icon(Icons.favorite, size: 18),
                  label: const Text('Yêu thích'),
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
        label: const Text('Thêm từ'),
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
            title: 'Có lỗi xảy ra',
            description: provider.error!,
          ),
          FilledButton(onPressed: provider.retry, child: const Text('Thử lại')),
        ],
      );
    }

    if (provider.words.isEmpty) {
      return FeaturePlaceholder(
        icon: provider.hasFilter ? Icons.search_off : Icons.menu_book,
        title: provider.hasFilter ? 'Không có từ phù hợp' : 'Bộ từ còn trống',
        description: provider.hasFilter
            ? 'Hãy thử đổi từ khóa hoặc bộ lọc.'
            : 'Bấm "Thêm từ" để thêm từ vựng đầu tiên.',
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
            tooltip: 'Phát âm',
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => _speak(context),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Yêu thích',
            icon: Icon(
              word.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: word.isFavorite ? theme.colorScheme.error : null,
            ),
            onPressed: () => provider.toggleFavorite(word),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _onMenu(context, v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Sửa')),
              PopupMenuItem(value: 'delete', child: Text('Xóa')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _speak(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context
        .read<TtsService>()
        .speak(word.word, language: deck.language);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Thiết bị chưa hỗ trợ phát âm. Hãy cài bộ Text-to-Speech.'),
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
    final ok = await showConfirmDialog(
      context,
      title: 'Xóa từ?',
      message: 'Từ "${word.word}" sẽ bị xóa khỏi bộ.',
    );
    if (!ok) return;

    final success = await provider.delete(word);
    messenger.showSnackBar(
      SnackBar(
        content: Text(success ? 'Đã xóa từ' : 'Không xóa được, thử lại sau'),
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
      const SnackBar(content: Text('Không lưu được. Vui lòng thử lại.')),
    );
  }
}
