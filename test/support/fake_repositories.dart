import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/data/repositories/deck_repository.dart';
import 'package:vocab_flashcard/data/repositories/word_repository.dart';

/// Repository lưu trong bộ nhớ, dùng cho test (không cần SQLite).
class FakeDeckRepository implements DeckRepository {
  FakeDeckRepository(this.words, {List<Deck>? decks}) : decks = decks ?? [];

  final List<Deck> decks;
  final FakeWordRepository words;
  int _nextId = 1;

  @override
  Future<List<Deck>> getAll() async => decks
      .map((d) => d.copyWith(
            wordCount: words.items.where((w) => w.deckId == d.id).length,
          ))
      .toList();

  @override
  Future<int> insert(Deck deck) async {
    final id = _nextId++;
    decks.add(deck.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(Deck deck) async {
    final i = decks.indexWhere((d) => d.id == deck.id);
    if (i >= 0) decks[i] = deck;
  }

  @override
  Future<void> delete(int id) async {
    decks.removeWhere((d) => d.id == id);
    words.items.removeWhere((w) => w.deckId == id);
  }
}

class FakeWordRepository implements WordRepository {
  final List<Word> items = [];
  int _nextId = 1;

  @override
  Future<List<Word>> getByDeck(
    int deckId, {
    String query = '',
    int? mastery,
    bool favoriteOnly = false,
  }) async {
    final q = query.trim().toLowerCase();
    return items.where((w) {
      if (w.deckId != deckId) return false;
      if (q.isNotEmpty &&
          !w.word.toLowerCase().contains(q) &&
          !w.meaning.toLowerCase().contains(q)) {
        return false;
      }
      if (mastery != null && w.mastery != mastery) return false;
      if (favoriteOnly && !w.isFavorite) return false;
      return true;
    }).toList();
  }

  @override
  Future<List<Word>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return items
        .where((w) =>
            w.word.toLowerCase().contains(q) ||
            w.meaning.toLowerCase().contains(q))
        .toList();
  }

  @override
  Future<int> insert(Word word) async {
    final id = _nextId++;
    items.add(word.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(Word word) async {
    final i = items.indexWhere((w) => w.id == word.id);
    if (i >= 0) items[i] = word;
  }

  @override
  Future<void> delete(int id) async => items.removeWhere((w) => w.id == id);

  @override
  Future<void> setFavorite(int id, bool value) async {
    final i = items.indexWhere((w) => w.id == id);
    if (i >= 0) items[i] = items[i].copyWith(isFavorite: value);
  }
}
