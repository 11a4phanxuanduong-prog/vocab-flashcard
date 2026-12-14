import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';

/// Chi tiết một từ: phiên âm, nghĩa, ví dụ và trạng thái ôn tập.
class WordDetailsScreen extends StatefulWidget {
  const WordDetailsScreen({super.key, required this.word});

  final Word word;

  @override
  State<WordDetailsScreen> createState() => _WordDetailsScreenState();
}

class _WordDetailsScreenState extends State<WordDetailsScreen> {
  late Word _word = widget.word;

  Future<void> _toggleFavorite() async {
    final repo = context.read<WordRepository>();
    final value = !_word.isFavorite;
    await repo.setFavorite(_word.id!, value);
    if (mounted) setState(() => _word = _word.copyWith(isFavorite: value));
  }

  String _statusLabel(BuildContext context) {
    if (_word.nextReview == null) return context.tr('Chưa học', 'Not studied yet');
    final end = DateTime.now().add(const Duration(days: 1));
    final due = _word.nextReview!.isBefore(DateTime(end.year, end.month, end.day));
    if (due) return context.tr('Đến hạn ôn', 'Due for review');
    return _word.mastery == MasteryLevel.mastered
        ? context.tr('Đã thuộc', 'Memorized')
        : context.tr('Đang học', 'Learning');
  }

  String _nextText(BuildContext context) {
    final n = _word.nextReview;
    if (n == null) return '—';
    return '${n.day.toString().padLeft(2, '0')}/${n.month.toString().padLeft(2, '0')}/${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final w = _word;
    final lang = context.read<DeckProvider>().deckById(w.deckId)?.language ?? 'en-GB';

    Widget infoCard(String title, Widget body) => Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                body,
              ],
            ),
          ),
        );

    Widget stat(String label, String value) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: theme.textTheme.titleMedium?.copyWith(fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(label,
                      style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Chi tiết từ', 'Word details')),
        actions: [
          IconButton(
            tooltip: context.tr('Đánh dấu từ này', 'Bookmark this word'),
            icon: Icon(
              w.isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: w.isFavorite ? scheme.primary : null,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        w.word,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(fontSize: 36),
                      ),
                      if (w.phonetic.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(w.phonetic,
                              style: TextStyle(
                                  fontSize: 16, color: scheme.onSurfaceVariant)),
                        ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (w.partOfSpeech.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                w.partOfSpeech,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          Material(
                            color: scheme.primaryContainer,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () =>
                                  context.read<TtsService>().speak(w.word, language: lang),
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: Icon(Icons.volume_up_rounded,
                                    color: scheme.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              infoCard(
                context.tr('Nghĩa', 'Meaning'),
                Text(w.meaning,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 18)),
              ),
              if (w.example.isNotEmpty) ...[
                const SizedBox(height: 12),
                infoCard(
                  context.tr('Ví dụ', 'Example'),
                  Text(
                    w.example,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      fontStyle: FontStyle.italic,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  stat(context.tr('Trạng thái', 'Status'), _statusLabel(context)),
                  const SizedBox(width: 10),
                  stat(context.tr('Ôn tiếp theo', 'Next review'), _nextText(context)),
                  const SizedBox(width: 10),
                  stat(context.tr('Khoảng ôn', 'Interval'),
                      context.tr('${w.intervalDays} ngày', '${w.intervalDays} d')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
