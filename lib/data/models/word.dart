/// Mức độ thuộc của một từ.
class MasteryLevel {
  MasteryLevel._();

  static const int notLearned = 0;
  static const int learning = 1;
  static const int mastered = 2;

  static const List<int> all = [notLearned, learning, mastered];

  static String label(int value) {
    switch (value) {
      case learning:
        return 'Đang học';
      case mastered:
        return 'Đã thuộc';
      case notLearned:
      default:
        return 'Chưa học';
    }
  }
}

/// Một từ vựng. Các trường easeFactor/intervalDays/repetitions/nextReview
/// dành cho thuật toán SM-2 ở bước 3.
class Word {
  const Word({
    this.id,
    required this.deckId,
    required this.word,
    this.phonetic = '',
    this.partOfSpeech = '',
    required this.meaning,
    this.example = '',
    this.imagePath,
    this.note = '',
    this.isFavorite = false,
    this.mastery = MasteryLevel.notLearned,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.nextReview,
    required this.createdAt,
  });

  final int? id;
  final int deckId;
  final String word;
  final String phonetic;
  final String partOfSpeech;
  final String meaning;
  final String example;
  final String? imagePath;
  final String note;
  final bool isFavorite;
  final int mastery;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime? nextReview;
  final DateTime createdAt;

  Word copyWith({
    int? id,
    int? deckId,
    String? word,
    String? phonetic,
    String? partOfSpeech,
    String? meaning,
    String? example,
    String? imagePath,
    bool clearImage = false,
    String? note,
    bool? isFavorite,
    int? mastery,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    DateTime? nextReview,
    DateTime? createdAt,
  }) {
    return Word(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      word: word ?? this.word,
      phonetic: phonetic ?? this.phonetic,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      meaning: meaning ?? this.meaning,
      example: example ?? this.example,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      mastery: mastery ?? this.mastery,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      nextReview: nextReview ?? this.nextReview,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'deck_id': deckId,
        'word': word,
        'phonetic': phonetic,
        'part_of_speech': partOfSpeech,
        'meaning': meaning,
        'example': example,
        'image_path': imagePath,
        'note': note,
        'is_favorite': isFavorite ? 1 : 0,
        'mastery': mastery,
        'ease_factor': easeFactor,
        'interval_days': intervalDays,
        'repetitions': repetitions,
        'next_review': nextReview?.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Word.fromMap(Map<String, Object?> map) {
    final next = map['next_review'] as int?;
    return Word(
      id: map['id'] as int?,
      deckId: map['deck_id'] as int,
      word: map['word'] as String,
      phonetic: (map['phonetic'] as String?) ?? '',
      partOfSpeech: (map['part_of_speech'] as String?) ?? '',
      meaning: map['meaning'] as String,
      example: (map['example'] as String?) ?? '',
      imagePath: map['image_path'] as String?,
      note: (map['note'] as String?) ?? '',
      isFavorite: ((map['is_favorite'] as int?) ?? 0) == 1,
      mastery: (map['mastery'] as int?) ?? MasteryLevel.notLearned,
      easeFactor: ((map['ease_factor'] as num?) ?? 2.5).toDouble(),
      intervalDays: (map['interval_days'] as int?) ?? 0,
      repetitions: (map['repetitions'] as int?) ?? 0,
      nextReview: next == null ? null : DateTime.fromMillisecondsSinceEpoch(next),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
