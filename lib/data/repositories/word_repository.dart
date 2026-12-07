import '../models/word.dart';

abstract class WordRepository {
  /// Lấy các từ của một bộ, có thể tìm kiếm và lọc.
  Future<List<Word>> getByDeck(
    int deckId, {
    String query = '',
    int? mastery,
    bool favoriteOnly = false,
  });

  /// Tìm từ theo từ khóa trong tất cả các bộ.
  Future<List<Word>> search(String query);

  Future<int> insert(Word word);

  Future<void> update(Word word);

  Future<void> delete(int id);

  Future<void> setFavorite(int id, bool value);
}
