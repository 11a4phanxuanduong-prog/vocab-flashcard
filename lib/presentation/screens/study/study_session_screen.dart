import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/sm2.dart';
import '../../../data/models/word.dart';
import '../../../data/services/tts_service.dart';
import '../../providers/deck_provider.dart';
import '../../providers/study_provider.dart';
import '../../widgets/flip_card.dart';

class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({super.key});

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  bool _flipped = false;
  bool _busy = false;

  Future<void> _rate(StudyProvider study, int rating) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await study.rate(rating);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _flipped = false;
    });
    if (!ok && study.sessionError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(study.sessionError!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyProvider>();
    final word = study.current;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) study.endSession();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(study.isSessionFinished ? 'Hoàn thành' : 'Học flashcard'),
        ),
        body: study.isSessionFinished || word == null
            ? _SummaryView(study: study)
            : _CardView(
                study: study,
                word: word,
                flipped: _flipped,
                busy: _busy,
                onFlip: () => setState(() => _flipped = !_flipped),
                onRate: (r) => _rate(study, r),
              ),
      ),
    );
  }
}

class _CardView extends StatelessWidget {
  const _CardView({
    required this.study,
    required this.word,
    required this.flipped,
    required this.busy,
    required this.onFlip,
    required this.onRate,
  });

  final StudyProvider study;
  final Word word;
  final bool flipped;
  final bool busy;
  final VoidCallback onFlip;
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final language =
        context.read<DeckProvider>().deckById(word.deckId)?.language ?? 'en-US';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: study.sessionProgress,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Còn ${study.remaining} thẻ',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.1, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: FlipCard(
                      key: ValueKey('${word.id}-${study.remaining}'),
                      showBack: flipped,
                      onTap: onFlip,
                      front: _Face(
                        color: theme.colorScheme.primaryContainer,
                        onColor: theme.colorScheme.onPrimaryContainer,
                        child: _Front(word: word, language: language),
                      ),
                      back: _Face(
                        color: theme.colorScheme.secondaryContainer,
                        onColor: theme.colorScheme.onSecondaryContainer,
                        child: _Back(word: word),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (!flipped)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: onFlip,
                      child: const Text('Hiện đáp án'),
                    ),
                  )
                else
                  Row(
                    children: [
                      for (final r in ReviewRating.all)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _RatingButton(
                              rating: r,
                              days: study.previewDays(r),
                              onPressed: busy ? null : () => onRate(r),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.color, required this.onColor, required this.child});

  final Color color;
  final Color onColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Card(
        color: color,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: onColor),
          child: IconTheme(
            data: IconThemeData(color: onColor),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: SingleChildScrollView(child: child)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({required this.word, required this.language});

  final Word word;
  final String language;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          word.word,
          style: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        if (word.phonetic.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(word.phonetic, style: textTheme.titleMedium),
        ],
        const SizedBox(height: 16),
        IconButton.filledTonal(
          icon: const Icon(Icons.volume_up),
          onPressed: () =>
              context.read<TtsService>().speak(word.word, language: language),
        ),
        const SizedBox(height: 16),
        Text('Chạm để lật thẻ', style: textTheme.bodySmall),
      ],
    );
  }
}

class _Back extends StatelessWidget {
  const _Back({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final image = word.imagePath;
    final hasImage = image != null && File(image).existsSync();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(image), height: 140, fit: BoxFit.cover),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          word.meaning,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        if (word.partOfSpeech.isNotEmpty) ...[
          const SizedBox(height: 8),
          Chip(label: Text(word.partOfSpeech)),
        ],
        if (word.example.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            word.example,
            style: textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
            textAlign: TextAlign.center,
          ),
        ],
        if (word.note.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Ghi chú: ${word.note}', style: textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.rating,
    required this.days,
    required this.onPressed,
  });

  final int rating;
  final int days;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = [scheme.error, scheme.tertiary, scheme.primary, scheme.secondary];
    final color = colors[rating];

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ReviewRating.label(rating),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(formatInterval(days), style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.study});

  final StudyProvider study;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final counts = study.ratingCounts;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, size: 88, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Hoàn thành phiên học!', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text('Bạn đã học ${study.sessionTotal} thẻ.',
                    style: theme.textTheme.bodyLarge),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final r in ReviewRating.all)
                      Chip(label: Text('${ReviewRating.label(r)}: ${counts[r]}')),
                  ],
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Xong'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
