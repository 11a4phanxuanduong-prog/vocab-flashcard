import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/core/utils/csv_parser.dart';
import 'package:vocab_flashcard/data/services/oxford_importer.dart';

void main() {
  final csv = File('assets/data/oxford3000.csv').readAsStringSync();
  final rows = CsvParser.parse(csv).skip(1).where((r) => r.length >= 8).toList();
  final decks = OxfordImporter.buildDecks(csv, DateTime(2026, 1, 1));

  group('dữ liệu bài học (assets/data/oxford3000.csv)', () {
    test('đủ 2.994 từ Oxford 3000 theo từng cấp, cộng từ mở rộng', () {
      int count(String level) => rows.where((r) => r[5] == level).length;
      expect(count('A1'), 900);
      expect(count('A2'), 797);
      expect(count('B1'), 698);
      expect(count('B2'), 599);
      expect(count('Mở rộng'), 15);
      expect(rows.length, 3009);
    });

    test('mọi từ đều có chủ đề và số bài', () {
      for (final r in rows) {
        expect(r[6].trim(), isNotEmpty, reason: r[0]);
        expect(int.tryParse(r[7]), isNotNull, reason: r[0]);
        expect(r[1].trim(), anyOf(isEmpty, startsWith('/')), reason: r[0]);
      }
    });

    test('mọi từ thuộc đúng một bài và bài có cỡ hợp lý', () {
      final inDecks = decks.fold<int>(0, (s, d) => s + d.words.length);
      expect(inDecks, rows.length);
      for (final d in decks.where((d) => d.deck.groupName != OxfordImporter.extraGroup)) {
        expect(d.words.length, inInclusiveRange(6, 14), reason: d.deck.fullName);
      }
    });

    test('số bài của mỗi chủ đề liên tục từ 1', () {
      final byTopic = <String, Set<int>>{};
      for (final r in rows) {
        byTopic.putIfAbsent('${r[5]}|${r[6]}', () => {}).add(int.parse(r[7]));
      }
      byTopic.forEach((k, lessons) {
        expect(lessons, {for (var i = 1; i <= lessons.length; i++) i}, reason: k);
      });
    });

    test('cấp A1 được chia hết thành các chủ đề, không chỉ vài chủ đề', () {
      final a1 = decks.where((d) => d.deck.groupName == 'Từ vựng A1');
      expect(a1.expand((d) => d.words).length, 900);
      expect(a1.map((d) => d.deck.topic).toSet().length, greaterThanOrEqualTo(15));
    });

    test('một số từ nằm đúng chủ đề đã chọn', () {
      String? topicOf(String word, String level) {
        for (final d in decks) {
          if (d.deck.groupName == 'Từ vựng $level' && d.words.any((w) => w.word == word)) {
            return d.deck.topic;
          }
        }
        return null;
      }

      expect(topicOf('mother', 'A1'), 'Con người & gia đình');
      expect(topicOf('apple', 'A1'), 'Thức ăn & đồ uống');
      expect(topicOf('dog', 'A1'), 'Động vật');
    });
  });
}
