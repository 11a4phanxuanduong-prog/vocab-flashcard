import '../database/database_helper.dart';
import '../models/deck_backup.dart';
import 'import_repository.dart';

class SqliteImportRepository implements ImportRepository {
  SqliteImportRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<int> migrateLegacyDecks() async {
    final db = await _helper.database;
    var removed = 0;
    await db.transaction((txn) async {
      final legacy = await txn.query(
        DatabaseHelper.tableDecks,
        // Kiểu cũ: "Oxford 3000 - A1", "Chủ đề: X" và các bộ trong nhóm "Từ vựng ..." chưa có chủ đề.
        where: "name LIKE 'Chủ đề: %' OR name LIKE 'Oxford 3000 - %' "
            "OR (group_name LIKE 'Từ vựng%' AND topic = '')",
      );
      for (final d in legacy) {
        final id = d['id'] as int;
        final group = d['group_name'] as String? ?? '';
        final words = await txn.query(
          DatabaseHelper.tableWords,
          where: 'deck_id = ?',
          whereArgs: [id],
        );

        var allMoved = true;
        for (final w in words) {
          final hasProgress = ((w['repetitions'] as int?) ?? 0) > 0 ||
              w['next_review'] != null ||
              ((w['is_favorite'] as int?) ?? 0) == 1;
          if (!hasProgress) continue;

          final target = group.isEmpty
              ? <Map<String, Object?>>[]
              : await txn.rawQuery(
                  'SELECT id, repetitions FROM ${DatabaseHelper.tableWords} '
                  'WHERE LOWER(word) = LOWER(?) AND part_of_speech = ? AND deck_id IN '
                  "(SELECT id FROM ${DatabaseHelper.tableDecks} WHERE group_name = ? AND topic != '') "
                  'LIMIT 1',
                  [w['word'], w['part_of_speech'], group],
                );
          if (target.isEmpty) {
            allMoved = false;
            continue;
          }
          final newId = target.first['id'] as int;
          // Từ trùng ở nhiều bộ cũ: giữ tiến độ của bản đã ôn nhiều hơn.
          if (((w['repetitions'] as int?) ?? 0) >= ((target.first['repetitions'] as int?) ?? 0)) {
            await txn.update(
              DatabaseHelper.tableWords,
              {
                'mastery': w['mastery'],
                'ease_factor': w['ease_factor'],
                'interval_days': w['interval_days'],
                'repetitions': w['repetitions'],
                'next_review': w['next_review'],
                'is_favorite': w['is_favorite'],
              },
              where: 'id = ?',
              whereArgs: [newId],
            );
          }
          await txn.update(
            DatabaseHelper.tableStudyLogs,
            {'word_id': newId, 'deck_id': await _deckIdOfWord(txn, newId)},
            where: 'word_id = ?',
            whereArgs: [w['id']],
          );
        }

        if (allMoved) {
          await txn.delete(DatabaseHelper.tableDecks, where: 'id = ?', whereArgs: [id]);
          removed++;
        }
      }
    });
    return removed;
  }

  static Future<int> _deckIdOfWord(dynamic txn, int wordId) async {
    final r = await txn.query(
      DatabaseHelper.tableWords,
      columns: ['deck_id'],
      where: 'id = ?',
      whereArgs: [wordId],
    );
    return r.first['deck_id'] as int;
  }

  @override
  Future<int> addDecks(List<DeckBackup> decks) async {
    final db = await _helper.database;
    var added = 0;
    await db.transaction((txn) async {
      for (final b in decks) {
        final exists = await txn.query(
          DatabaseHelper.tableDecks,
          columns: ['id'],
          where: 'name = ? AND group_name = ? AND topic = ?',
          whereArgs: [b.deck.name, b.deck.groupName, b.deck.topic],
          limit: 1,
        );
        if (exists.isNotEmpty) continue;

        final deckMap = b.deck.toMap()..remove('id');
        final deckId = await txn.insert(DatabaseHelper.tableDecks, deckMap);
        final batch = txn.batch();
        for (final w in b.words) {
          final m = w.toMap()
            ..remove('id')
            ..['deck_id'] = deckId;
          batch.insert(DatabaseHelper.tableWords, m);
        }
        await batch.commit(noResult: true);
        added += b.words.length;
      }
    });
    return added;
  }
}
