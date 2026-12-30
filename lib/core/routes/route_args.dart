import '../../data/models/deck.dart';
import '../../data/models/word.dart';

class DeckDetailArgs {
  const DeckDetailArgs(this.deck, {this.initialQuery = ''});

  final Deck deck;
  final String initialQuery;
}

/// Nguồn thẻ của một phiên flashcard.
enum FlashcardMode {
  /// Các từ của một bài hoặc bộ từ.
  lesson,

  /// Các từ đến hạn ôn.
  due,

  /// Từ đến hạn và từ mới theo mục tiêu ngày.
  today,

  /// Các từ hay sai.
  hard,
}

/// Mở một phiên flashcard. [deck] chỉ dùng khi học một bài.
class FlashcardArgs {
  const FlashcardArgs({required this.title, this.deck, FlashcardMode? mode})
      : mode = mode ?? (deck == null ? FlashcardMode.due : FlashcardMode.lesson);

  final String title;
  final Deck? deck;
  final FlashcardMode mode;
}

class DeckFormArgs {
  const DeckFormArgs({this.deck});

  /// null = tạo bộ từ mới.
  final Deck? deck;
}

class WordFormArgs {
  const WordFormArgs({required this.deck, this.word});

  final Deck deck;

  /// null = thêm từ mới.
  final Word? word;
}
