import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/core/utils/csv_parser.dart';
import 'package:vocab_flashcard/data/services/topic_importer.dart';

void main() {
  group('Từ vựng theo chủ đề (assets/data/topics.csv)', () {
    test('topics.csv tạo bộ chủ đề nhỏ nằm trong nhóm theo cấp độ', () {
      final csv = File('assets/data/topics.csv').readAsStringSync();
      final decks = TopicImporter.buildDecks(csv, DateTime(2026, 1, 1));
      expect(decks.fold<int>(0, (s, d) => s + d.words.length), 480);
      for (final d in decks) {
        expect(d.deck.groupName, matches(RegExp(r'^Từ vựng (A1|A2|B1|B2|mở rộng)$')));
        expect(d.deck.name, isNot(startsWith(TopicImporter.legacyNamePrefix)));
        expect(d.deck.description, contains('Do AI soạn'));
        expect(d.words.every((w) => w.phonetic.startsWith('/')), isTrue);
      }
      // "Gia đình" nằm trong nhóm A1.
      final family = decks.firstWhere((d) => d.deck.name == 'Gia đình');
      expect(family.deck.groupName, 'Từ vựng A1');
      expect(family.words.length, greaterThanOrEqualTo(12));
      // Cặp (nhóm, chủ đề) không trùng và nhóm xếp từ A1 trở lên.
      final keys = decks.map((d) => '${d.deck.groupName}|${d.deck.name}').toSet();
      expect(keys.length, decks.length);
      expect(decks.first.deck.groupName, 'Từ vựng A1');
    });

    test('cấp độ của chủ đề khớp với Oxford 3000', () {
      final ox = <String, String>{};
      for (final r in CsvParser.parse(File('assets/data/oxford3000.csv').readAsStringSync()).skip(1)) {
        ox.putIfAbsent(r[0].toLowerCase(), () => r[5].trim());
      }
      for (final r in CsvParser.parse(File('assets/data/topics.csv').readAsStringSync()).skip(1)) {
        expect(r[6].trim(), ox[r[0].toLowerCase()] ?? TopicImporter.extraLevel, reason: r[0]);
      }
    });
  });
}
