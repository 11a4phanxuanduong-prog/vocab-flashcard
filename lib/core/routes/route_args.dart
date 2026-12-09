import '../../data/models/deck.dart';
import '../../data/models/word.dart';

class DeckDetailArgs {
  const DeckDetailArgs(this.deck, {this.initialQuery = ''});

  final Deck deck;
  final String initialQuery;
}

/// Mở một bài flashcard. [deck] null nghĩa là phiên "Ôn hôm nay".
class FlashcardArgs {
  const FlashcardArgs({required this.title, this.deck});

  final String title;
  final Deck? deck;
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
