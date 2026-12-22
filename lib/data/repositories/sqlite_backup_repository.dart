import '../database/database_helper.dart';
import '../models/deck.dart';
import '../models/deck_backup.dart';
import '../models/word.dart';
import 'backup_repository.dart';

class SqliteBackupRepository implements BackupRepository {
  SqliteBackupRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<DeckBackup>> exportAll() async {
    final db = await _helper.database;
    final deckRows = await db.query(DatabaseHelper.tableDecks, orderBy: 'id ASC');
    final result = <DeckBackup>[];
    for (final row in deckRows) {
      final deck = Deck.fromMap(row);
      final wordRows = await db.query(
        DatabaseHelper.tableWords,
        where: 'deck_id = ?',
        whereArgs: [deck.id],
        orderBy: 'id ASC',
      );
      result.add(DeckBackup(deck: deck, words: wordRows.map(Word.fromMap).toList()));
    }
    return result;
  }

  @override
  Future<HistoryBackup> exportHistory() async {
    final db = await _helper.database;
    Future<List<Map<String, Object?>>> rows(String table) async => [
          for (final row in await db.query(table, orderBy: 'id ASC'))
            {...row}..remove('id'),
        ];
    return HistoryBackup(
      logs: await rows(DatabaseHelper.tableStudyLogs),
      quizzes: await rows(DatabaseHelper.tableQuizResults),
    );
  }

  @override
  Future<void> replaceAll(List<DeckBackup> data, {HistoryBackup? history}) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.tableWords);
      await txn.delete(DatabaseHelper.tableDecks);

      final deckIds = <int, int>{};
      final wordIds = <int, int>{};
      for (final b in data) {
        final deckMap = b.deck.toMap()..remove('id');
        final deckId = await txn.insert(DatabaseHelper.tableDecks, deckMap);

        if (b.deck.id != null) deckIds[b.deck.id!] = deckId;

        final batch = txn.batch();
        for (final w in b.words) {
          final m = w.toMap()
            ..remove('id')
            ..['deck_id'] = deckId
            ..['image_path'] = null; // ảnh chỉ nằm trên máy, không đồng bộ
          batch.insert(DatabaseHelper.tableWords, m);
        }
        final newIds = await batch.commit();
        for (var i = 0; i < b.words.length; i++) {
          final oldId = b.words[i].id;
          if (oldId != null) wordIds[oldId] = newIds[i] as int;
        }
      }

      if (history == null) return;
      final mapped = history.remapped(wordIds: wordIds, deckIds: deckIds);
      await txn.delete(DatabaseHelper.tableStudyLogs);
      await txn.delete(DatabaseHelper.tableQuizResults);
      final batch = txn.batch();
      for (final row in mapped.logs) {
        batch.insert(DatabaseHelper.tableStudyLogs, row);
      }
      for (final row in mapped.quizzes) {
        batch.insert(DatabaseHelper.tableQuizResults, row);
      }
      await batch.commit(noResult: true);
    });
  }
}
