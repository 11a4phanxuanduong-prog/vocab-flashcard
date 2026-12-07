import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/csv_parser.dart';
import '../models/deck.dart';
import '../models/deck_backup.dart';
import '../models/word.dart';
import '../repositories/import_repository.dart';

/// Nạp danh sách Oxford 3000 (file CSV trong assets) thành 4 bộ từ theo cấp độ CEFR.
class OxfordImporter {
  OxfordImporter(this._repository, {AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/data/oxford3000.csv';
  static const String _flagKey = 'oxford3000_imported_v1';

  static const Map<String, String> _levelNames = {
    'A1': 'Sơ cấp',
    'A2': 'Cơ bản',
    'B1': 'Trung cấp',
    'B2': 'Trung cấp cao',
  };

  final ImportRepository _repository;
  final AssetBundle _bundle;

  /// Chỉ nạp ở lần chạy đầu. Trả về số từ đã thêm (0 nếu đã nạp trước đó).
  Future<int> importIfFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_flagKey) ?? false) return 0;
    final added = await importNow();
    await prefs.setBool(_flagKey, true);
    return added;
  }

  /// Nạp ngay (bộ nào đã tồn tại sẽ được bỏ qua). Trả về số từ đã thêm.
  Future<int> importNow() async {
    final csv = await _bundle.loadString(assetPath);
    final decks = buildDecks(csv, DateTime.now());
    return _repository.addDecks(decks);
  }

  /// Chuyển nội dung CSV thành các bộ từ. Tách riêng để dễ kiểm thử.
  /// Cột: word, phonetic, partOfSpeech, meaning, example, level.
  static List<DeckBackup> buildDecks(String csv, DateTime now) {
    final rows = CsvParser.parse(csv);
    if (rows.length < 2) return const [];

    final byLevel = <String, List<Word>>{};
    for (final r in rows.skip(1)) {
      if (r.length < 6) continue;
      final word = r[0].trim();
      final meaning = r[3].trim();
      final level = r[5].trim();
      if (word.isEmpty || meaning.isEmpty || level.isEmpty) continue;
      byLevel.putIfAbsent(level, () => []).add(
            Word(
              deckId: 0,
              word: word,
              phonetic: r[1].trim(),
              partOfSpeech: r[2].trim(),
              meaning: meaning,
              example: r[4].trim(),
              createdAt: now,
            ),
          );
    }

    final levels = byLevel.keys.toList()..sort();
    final result = <DeckBackup>[];
    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      final words = byLevel[level]!;
      result.add(
        DeckBackup(
          deck: Deck(
            name: 'Oxford 3000 - $level',
            description:
                'Từ vựng Oxford 3000, trình độ $level (${_levelNames[level] ?? level}). '
                '${words.length} từ.',
            colorIndex: i % 7,
            language: 'en-GB',
            groupName: 'Từ vựng $level',
            createdAt: now,
          ),
          words: words,
        ),
      );
    }
    return result;
  }
}
