import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/csv_parser.dart';
import '../models/deck.dart';
import '../models/deck_backup.dart';
import '../models/word.dart';
import '../repositories/import_repository.dart';

/// Nạp các bộ từ vựng theo chủ đề nhỏ (Gia đình, Du lịch, Công việc...) ở lần chạy đầu.
/// Mỗi chủ đề nhỏ nằm trong một nhóm lớn theo cấp độ, ví dụ "Từ vựng A1" > "Gia đình".
class TopicImporter {
  TopicImporter(this._repository, {AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/data/topics.csv';
  static const String _flagKey = 'topics_imported_v2';

  /// Tên cũ (v1: mỗi chủ đề là một bộ riêng, không chia cấp độ).
  static const String legacyNamePrefix = 'Chủ đề: ';

  /// Nhóm cho các từ không có trong Oxford 3000 nên không xác định được cấp độ.
  static const String extraLevel = 'Mở rộng';
  static const String extraGroup = 'Từ vựng mở rộng';

  static String groupOf(String level) =>
      level == extraLevel ? extraGroup : 'Từ vựng $level';

  final ImportRepository _repository;
  final AssetBundle _bundle;

  Future<int> importIfFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_flagKey) ?? false) return 0;
    final csv = await _bundle.loadString(assetPath);
    // Bản v1 để lại các bộ "Chủ đề: X"; thay bằng cấu trúc mới nếu chưa học gì.
    await _repository.removeUnstudiedDecks(legacyNamePrefix);
    final added = await _repository.addDecks(buildDecks(csv, DateTime.now()));
    await prefs.setBool(_flagKey, true);
    return added;
  }

  /// Cột: word, phonetic, partOfSpeech, meaning, example, topic, level.
  /// Cấp độ lấy từ danh sách Oxford 3000; từ nằm ngoài danh sách có level "Mở rộng".
  static List<DeckBackup> buildDecks(String csv, DateTime now) {
    final rows = CsvParser.parse(csv);
    if (rows.length < 2) return const [];

    final topicOrder = <String>[];
    final byKey = <String, List<Word>>{};
    final keys = <String, (String level, String topic)>{};
    for (final r in rows.skip(1)) {
      if (r.length < 7) continue;
      final word = r[0].trim();
      final meaning = r[3].trim();
      final topic = r[5].trim();
      final level = r[6].trim();
      if (word.isEmpty || meaning.isEmpty || topic.isEmpty || level.isEmpty) {
        continue;
      }
      if (!topicOrder.contains(topic)) topicOrder.add(topic);
      final key = '$level|$topic';
      keys[key] = (level, topic);
      byKey.putIfAbsent(key, () => []).add(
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

    int levelRank(String l) {
      final i = ['A1', 'A2', 'B1', 'B2'].indexOf(l);
      return i < 0 ? 99 : i;
    }

    final ordered = keys.keys.toList()
      ..sort((a, b) {
        final c = levelRank(keys[a]!.$1).compareTo(levelRank(keys[b]!.$1));
        return c != 0
            ? c
            : topicOrder.indexOf(keys[a]!.$2).compareTo(topicOrder.indexOf(keys[b]!.$2));
      });

    return [
      for (final k in ordered)
        DeckBackup(
          deck: Deck(
            name: keys[k]!.$2,
            groupName: groupOf(keys[k]!.$1),
            description: 'Chủ đề ${keys[k]!.$2.toLowerCase()}, '
                '${keys[k]!.$1 == extraLevel ? 'ngoài Oxford 3000' : 'cấp ${keys[k]!.$1} theo Oxford 3000'}. '
                '${byKey[k]!.length} từ. Do AI soạn, chưa kiểm duyệt.',
            colorIndex: topicOrder.indexOf(keys[k]!.$2) % 7,
            language: 'en-GB',
            createdAt: now,
          ),
          words: byKey[k]!,
        ),
    ];
  }
}
