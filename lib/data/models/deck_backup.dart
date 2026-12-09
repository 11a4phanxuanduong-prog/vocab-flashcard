import 'deck.dart';
import 'word.dart';

/// Một bộ từ cùng các từ của nó, dùng để sao lưu lên đám mây / khôi phục.
class DeckBackup {
  const DeckBackup({required this.deck, required this.words});

  final Deck deck;
  final List<Word> words;

  Map<String, Object?> toJson() => {
        'name': deck.name,
        'description': deck.description,
        'color': deck.colorIndex,
        'language': deck.language,
        'group': deck.groupName,
        'topic': deck.topic,
        'createdAt': deck.createdAt.millisecondsSinceEpoch,
        'words': [
          for (final w in words)
            {
              'word': w.word,
              'phonetic': w.phonetic,
              'partOfSpeech': w.partOfSpeech,
              'meaning': w.meaning,
              'example': w.example,
              'note': w.note,
              'isFavorite': w.isFavorite,
              'mastery': w.mastery,
              'easeFactor': w.easeFactor,
              'intervalDays': w.intervalDays,
              'repetitions': w.repetitions,
              'nextReview': w.nextReview?.millisecondsSinceEpoch,
              'createdAt': w.createdAt.millisecondsSinceEpoch,
            },
        ],
      };

  factory DeckBackup.fromJson(Map<String, dynamic> j) {
    int toInt(Object? v, [int fallback = 0]) => (v as num?)?.toInt() ?? fallback;

    final deck = Deck(
      name: (j['name'] as String?) ?? '',
      description: (j['description'] as String?) ?? '',
      colorIndex: toInt(j['color']),
      language: (j['language'] as String?) ?? 'en-US',
      groupName: (j['group'] as String?) ?? '',
      topic: (j['topic'] as String?) ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        toInt(j['createdAt'], DateTime.now().millisecondsSinceEpoch),
      ),
    );

    final rawWords = (j['words'] as List?) ?? const [];
    final words = rawWords.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final next = m['nextReview'];
      return Word(
        deckId: 0,
        word: (m['word'] as String?) ?? '',
        phonetic: (m['phonetic'] as String?) ?? '',
        partOfSpeech: (m['partOfSpeech'] as String?) ?? '',
        meaning: (m['meaning'] as String?) ?? '',
        example: (m['example'] as String?) ?? '',
        note: (m['note'] as String?) ?? '',
        isFavorite: (m['isFavorite'] as bool?) ?? false,
        mastery: toInt(m['mastery']),
        easeFactor: ((m['easeFactor'] as num?) ?? 2.5).toDouble(),
        intervalDays: toInt(m['intervalDays']),
        repetitions: toInt(m['repetitions']),
        nextReview: next == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(toInt(next)),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          toInt(m['createdAt'], DateTime.now().millisecondsSinceEpoch),
        ),
      );
    }).toList();

    return DeckBackup(deck: deck, words: words);
  }
}
