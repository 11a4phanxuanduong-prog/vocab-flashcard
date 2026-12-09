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
    const csv = 'word,phonetic,partOfSpeech,meaning,example,level,topic,lesson\n'
        'able,,adj,"có thể, có khả năng",He is able to swim.,A2,Tính từ mô tả,1\n'
        'abandon,,v,từ bỏ,They abandoned it.,B2,Hoạt động & sự kiện,1\n'
        'action,,n,hành động,Take action.,A1,Hoạt động & sự kiện,2\n'
        'act,,v,hành động,Act now.,A1,Hoạt động & sự kiện,1\n'
        'luggage,,n,hành lý,My luggage is heavy.,Mở rộng,Du lịch & địa điểm,1\n'
        ',,n,thiếu từ,x,A1,Hoạt động & sự kiện,1\n'
        'noLesson,,n,thiếu bài,x,A1,Hoạt động & sự kiện,\n';

    test('mỗi (cấp, chủ đề, bài) là một bộ, xếp theo cấp rồi chủ đề rồi bài', () {
      final decks = OxfordImporter.buildDecks(csv, DateTime(2026, 1, 1));
      expect(
        decks.map((d) => '${d.deck.groupName}|${d.deck.topic}|${d.deck.name}'),
        [
          'Từ vựng A1|Hoạt động & sự kiện|Bài 1',
          'Từ vựng A1|Hoạt động & sự kiện|Bài 2',
          'Từ vựng A2|Tính từ mô tả|Bài 1',
          'Từ vựng B2|Hoạt động & sự kiện|Bài 1',
          'Từ vựng mở rộng|Du lịch & địa điểm|Bài 1',
        ],
      );
      expect(decks.first.words.single.word, 'act');
      expect(decks[2].words.single.meaning, 'có thể, có khả năng');
    });

    test('bỏ dòng thiếu từ, nghĩa hoặc số bài', () {
      final decks = OxfordImporter.buildDecks(csv, DateTime(2026, 1, 1));
      final all = decks.expand((d) => d.words).map((w) => w.word);
      expect(all, isNot(contains('noLesson')));
      expect(all.length, 5);
    });

    test('tên đầy đủ và tiêu đề của bài', () {
      final d = OxfordImporter.buildDecks(csv, DateTime(2026, 1, 1)).first.deck;
      expect(d.fullName, 'Từ vựng A1 › Hoạt động & sự kiện › Bài 1');
      expect(d.title, 'Hoạt động & sự kiện · Bài 1');
    });

    test('file rỗng cho danh sách rỗng', () {
      expect(OxfordImporter.buildDecks('', DateTime.now()), isEmpty);
    });
  });
}
