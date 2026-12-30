import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/csv_parser.dart';
import '../models/deck.dart';
import '../models/deck_backup.dart';
import '../models/word.dart';
import '../repositories/import_repository.dart';
import 'oxford_corrections.dart';

/// Nạp Oxford 3000 từ file CSV trong assets thành các bài học nhỏ (khoảng 10 từ).
///
/// Cấu trúc: nhóm theo cấp CEFR ("Từ vựng A1") › chủ đề ("Con người & gia đình") › bài ("Bài 1").
/// Mọi từ trong file đều thuộc đúng một bài.
class OxfordImporter {
  OxfordImporter(this._repository, {AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/data/oxford3000.csv';
  static const String _flagKey = 'oxford_lessons_imported_v4';
  static const String _migrateKey = 'oxford_legacy_migrated_v4';
  static const String _fixKey = 'oxford_data_fixed_v5';

  /// Từ ngoài Oxford 3000 (do AI thêm) nằm ở cấp này.
  static const String extraLevel = 'Mở rộng';
  static const String extraGroup = 'Từ vựng mở rộng';

  static String groupOf(String level) =>
      level == extraLevel ? extraGroup : 'Từ vựng $level';

  static const Map<String, String> _levelNames = {
    'A1': 'sơ cấp',
    'A2': 'cơ bản',
    'B1': 'trung cấp',
    'B2': 'trung cấp cao',
  };

  final ImportRepository _repository;
  final AssetBundle _bundle;

  static String _own(String key, String uid) => '$key@$uid';

  /// Kho chung của bản cũ đã được giao cho [uid]: các mốc đã nạp đi theo kho đó.
  static Future<void> adoptSharedFlags(SharedPreferences prefs, String uid) async {
    for (final key in const [_flagKey, _migrateKey]) {
      if (prefs.getBool(key) ?? false) await prefs.setBool(_own(key, uid), true);
      await prefs.remove(key);
    }
  }

  /// Chuẩn bị kho của tài khoản [uid]: nạp ở lần đầu, chuyển bộ kiểu cũ và sửa dữ liệu sai.
  /// Trả về số từ đã thêm (0 nếu đã nạp).
  Future<int> prepare(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final flagKey = _own(_flagKey, uid);
    final migrateKey = _own(_migrateKey, uid);
    final fixKey = _own(_fixKey, uid);
    var added = 0;
    if (!(prefs.getBool(flagKey) ?? false)) {
      added = await importNow();
      await prefs.setBool(flagKey, true);
    }
    // Bản cũ nạp mỗi cấp một bộ lớn và các bộ chủ đề riêng: chép tiến độ học sang bài mới rồi bỏ bộ cũ.
    if (!(prefs.getBool(migrateKey) ?? false)) {
      await _repository.migrateLegacyDecks();
      await prefs.setBool(migrateKey, true);
    }
    if (!(prefs.getBool(fixKey) ?? false)) {
      await fixData();
      await prefs.setBool(fixKey, true);
    }
    return added;
  }

  /// Đưa phiên âm và chủ đề đã sửa trong CSV vào dữ liệu có sẵn, giữ nguyên tiến độ học.
  /// Gọi lại sau khi khôi phục, vì bản sao lưu cũ còn chứa dữ liệu sai.
  Future<int> fixData() async {
    final csv = await _bundle.loadString(assetPath);
    return _repository.applyCorrections(
      buildDecks(csv, DateTime.now()),
      oldPhonetics: oldPhonetics,
    );
  }

  /// Nạp ngay (bài nào đã tồn tại sẽ được bỏ qua). Trả về số từ đã thêm.
  Future<int> importNow() async {
    final csv = await _bundle.loadString(assetPath);
    return _repository.addDecks(buildDecks(csv, DateTime.now()));
  }

  /// Cột: word, phonetic, partOfSpeech, meaning, example, level, topic, lesson.
  static List<DeckBackup> buildDecks(String csv, DateTime now) {
    final rows = CsvParser.parse(csv);
    if (rows.length < 2) return const [];

    const order = ['A1', 'A2', 'B1', 'B2', extraLevel];
    final lessons = <String, List<Word>>{};
    final keyInfo = <String, (String level, String topic, int lesson)>{};
    final topicOrder = <String>[];

    for (final r in rows.skip(1)) {
      if (r.length < 8) continue;
      final word = r[0].trim();
      final meaning = r[3].trim();
      final level = r[5].trim();
      final topic = r[6].trim();
      final lesson = int.tryParse(r[7].trim());
      if (word.isEmpty || meaning.isEmpty || level.isEmpty || topic.isEmpty || lesson == null) {
        continue;
      }
      if (!topicOrder.contains(topic)) topicOrder.add(topic);
      final key = '$level|$topic|$lesson';
      keyInfo[key] = (level, topic, lesson);
      lessons.putIfAbsent(key, () => []).add(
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
      final i = order.indexOf(l);
      return i < 0 ? 99 : i;
    }

    final keys = lessons.keys.toList()
      ..sort((a, b) {
        final x = keyInfo[a]!, y = keyInfo[b]!;
        final c = levelRank(x.$1).compareTo(levelRank(y.$1));
        if (c != 0) return c;
        final t = topicOrder.indexOf(x.$2).compareTo(topicOrder.indexOf(y.$2));
        return t != 0 ? t : x.$3.compareTo(y.$3);
      });

    return [
      for (final k in keys)
        DeckBackup(
          deck: Deck(
            name: 'Bài ${keyInfo[k]!.$3}',
            topic: keyInfo[k]!.$2,
            groupName: groupOf(keyInfo[k]!.$1),
            description: keyInfo[k]!.$1 == extraLevel
                ? '${keyInfo[k]!.$2}, ngoài Oxford 3000. ${lessons[k]!.length} từ. Do AI soạn, chưa kiểm duyệt.'
                : '${keyInfo[k]!.$2}, cấp ${keyInfo[k]!.$1} (${_levelNames[keyInfo[k]!.$1] ?? ''}). '
                    '${lessons[k]!.length} từ.',
            colorIndex: topicOrder.indexOf(keyInfo[k]!.$2) % 7,
            language: 'en-GB',
            createdAt: now,
          ),
          words: lessons[k]!,
        ),
    ];
  }
}
