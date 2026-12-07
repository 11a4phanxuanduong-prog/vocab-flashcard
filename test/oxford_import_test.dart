import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/core/utils/csv_parser.dart';
import 'package:vocab_flashcard/data/services/oxford_importer.dart';

void main() {
  group('CsvParser', () {
    test('đọc ô có dấu phẩy, ngoặc kép và xuống dòng', () {
      final rows = CsvParser.parse('a,b,c\n"x, y","he said ""hi""",z\r\n\n');
      expect(rows.length, 2);
      expect(rows[1], ['x, y', 'he said "hi"', 'z']);
    });

    test('bỏ BOM ở đầu file', () {
      final rows = CsvParser.parse('﻿word,meaning\nok,tốt');
      expect(rows.first.first, 'word');
      expect(rows[1], ['ok', 'tốt']);
    });
  });

  group('OxfordImporter.buildDecks', () {
    const csv = 'word,phonetic,partOfSpeech,meaning,example,level\n'
        'able,,adj,"có thể, có khả năng",He is able to swim.,A2\n'
        'abandon,,v,từ bỏ,They abandoned it.,B2\n'
        'action,,n,hành động,Take action.,A1\n'
        ',,n,thiếu từ,x,A1\n';

    test('nhóm từ theo cấp độ và bỏ dòng thiếu dữ liệu', () {
      final decks = OxfordImporter.buildDecks(csv, DateTime(2026, 1, 1));
      expect(decks.map((d) => d.deck.name),
          ['Oxford 3000 - A1', 'Oxford 3000 - A2', 'Oxford 3000 - B2']);
      expect(decks.first.words.single.word, 'action');
      expect(decks[1].words.single.meaning, 'có thể, có khả năng');
    });

    test('file rỗng cho danh sách rỗng', () {
      expect(OxfordImporter.buildDecks('', DateTime.now()), isEmpty);
    });
  });
}
