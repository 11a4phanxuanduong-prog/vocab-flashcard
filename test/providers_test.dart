import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/presentation/providers/deck_provider.dart';
import 'package:vocab_flashcard/presentation/providers/word_provider.dart';

import 'support/fake_repositories.dart';

Deck _deck(String name) => Deck(name: name, createdAt: DateTime(2026, 1, 1));

Word _word(int deckId, String word, String meaning, {bool fav = false, int mastery = 0}) =>
    Word(
      deckId: deckId,
      word: word,
      meaning: meaning,
      isFavorite: fav,
      mastery: mastery,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('DeckProvider', () {
    test('thêm, sửa, xóa bộ từ', () async {
      final words = FakeWordRepository();
      final provider = DeckProvider(FakeDeckRepository(words), words);

      expect(await provider.addDeck(_deck('IELTS')), isTrue);
      expect(provider.decks.length, 1);

      final saved = provider.decks.first;
      await provider.updateDeck(saved.copyWith(name: 'IELTS 7.0'));
      expect(provider.decks.first.name, 'IELTS 7.0');

      await provider.deleteDeck(provider.decks.first);
      expect(provider.decks, isEmpty);
    });

    test('gom bộ từ nhỏ vào nhóm lớn theo thứ tự cấp độ', () async {
      final words = FakeWordRepository();
      final decks = FakeDeckRepository(words);
      final provider = DeckProvider(decks, words);

      Deck g(String name, String group) =>
          Deck(name: name, groupName: group, createdAt: DateTime(2026, 1, 1));
      await decks.insert(g('Du lịch', 'Từ vựng B1'));
      await decks.insert(g('Gia đình', 'Từ vựng A1'));
      await decks.insert(g('Du lịch', 'Từ vựng A1'));
      await decks.insert(_deck('Của tôi'));
      await provider.load();

      expect(provider.groups.map((x) => x.name), ['Từ vựng A1', 'Từ vựng B1']);
      expect(provider.groups.first.decks.map((d) => d.name), ['Gia đình', 'Du lịch']);
      expect(provider.ungroupedDecks.map((d) => d.name), ['Của tôi']);
      // Chủ đề trùng tên ở hai nhóm vẫn phân biệt được.
      expect(provider.groups.first.decks.last.fullName, 'Từ vựng A1 › Du lịch');

      provider.setQuery('b1');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(provider.groups.map((x) => x.name), ['Từ vựng B1']);
    });

    test('tìm kiếm theo tên bộ từ và theo từ vựng', () async {
      final words = FakeWordRepository();
      final decks = FakeDeckRepository(words);
      final provider = DeckProvider(decks, words);

      final id = await decks.insert(_deck('TOEIC'));
      await decks.insert(_deck('Giao tiếp'));
      await words.insert(_word(id, 'invoice', 'hóa đơn'));
      await provider.load();

      provider.setQuery('toe');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(provider.decks.map((d) => d.name), ['TOEIC']);

      provider.setQuery('invoice');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(provider.matchedWords.single.word, 'invoice');
    });
  });

  group('WordProvider', () {
    test('lọc theo mức độ thuộc và yêu thích', () async {
      final words = FakeWordRepository();
      await words.insert(_word(1, 'apple', 'quả táo', fav: true));
      await words.insert(_word(1, 'book', 'quyển sách', mastery: MasteryLevel.mastered));
      await words.insert(_word(2, 'other', 'bộ khác'));

      final provider = WordProvider(words, 1);
      await provider.load();
      expect(provider.words.length, 2);

      provider.toggleFavoriteOnly();
      await Future<void>.delayed(Duration.zero);
      expect(provider.words.single.word, 'apple');

      provider.toggleFavoriteOnly();
      provider.setMastery(MasteryLevel.mastered);
      await Future<void>.delayed(Duration.zero);
      expect(provider.words.single.word, 'book');
    });

    test('thêm từ gọi onChanged để cập nhật số từ của bộ', () async {
      final words = FakeWordRepository();
      var changed = 0;
      final provider = WordProvider(words, 1, onChanged: () => changed++);

      await provider.add(_word(1, 'cat', 'con mèo'));
      expect(provider.words.length, 1);
      expect(changed, 1);
    });
  });

  test('Word.toMap/fromMap giữ nguyên dữ liệu', () {
    final w = _word(3, 'hello', 'xin chào', fav: true, mastery: 1)
        .copyWith(id: 9, phonetic: '/həˈləʊ/', partOfSpeech: 'interj');
    final back = Word.fromMap(w.toMap());
    expect(back.id, 9);
    expect(back.word, 'hello');
    expect(back.isFavorite, isTrue);
    expect(back.mastery, 1);
    expect(back.phonetic, '/həˈləʊ/');
  });
}
