import 'deck.dart';
import 'word.dart';

/// Một bộ từ cùng các từ của nó, dùng để sao lưu lên đám mây / khôi phục.
class DeckBackup {
  const DeckBackup({required this.deck, required this.words});

  final Deck deck;
  final List<Word> words;

  Map<String, Object?> toJson() => {
        'id': deck.id,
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
              'id': w.id,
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
      id: (j['id'] as num?)?.toInt(),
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
        id: (m['id'] as num?)?.toInt(),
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

/// Lịch sử học và kết quả quiz. Mỗi dòng là một hàng của bảng `study_logs`
/// hoặc `quiz_results` (không kèm cột `id`), giữ id từ/bộ của máy đã sao lưu.
class HistoryBackup {
  const HistoryBackup({this.logs = const [], this.quizzes = const []});

  final List<Map<String, Object?>> logs;
  final List<Map<String, Object?>> quizzes;

  /// Đổi id từ/bộ cũ sang id mới sau khi khôi phục. Lịch sử của từ hoặc bộ
  /// đã bị xóa nhận id âm: vẫn được tính vào chuỗi ngày và thống kê,
  /// nhưng không bao giờ trùng với id của từ mới.
  HistoryBackup remapped({
    required Map<int, int> wordIds,
    required Map<int, int> deckIds,
  }) {
    Object? map(Object? old, Map<int, int> ids) {
      if (old == null) return null;
      final id = (old as num).toInt();
      return ids[id] ?? -id.abs();
    }

    return HistoryBackup(
      logs: [
        for (final l in logs)
          {
            ...l,
            'word_id': map(l['word_id'], wordIds),
            'deck_id': map(l['deck_id'], deckIds),
          },
      ],
      quizzes: [
        for (final q in quizzes) {...q, 'deck_id': map(q['deck_id'], deckIds)},
      ],
    );
  }
}
