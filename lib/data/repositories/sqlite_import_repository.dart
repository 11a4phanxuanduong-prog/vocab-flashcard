import '../database/database_helper.dart';
import '../models/deck_backup.dart';
import 'import_repository.dart';

class SqliteImportRepository implements ImportRepository {
  SqliteImportRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<int> removeUnstudiedDecks(String namePrefix) async {
    final db = await _helper.database;
    var removed = 0;
    await db.transaction((txn) async {
      final decks = await txn.query(
        DatabaseHelper.tableDecks,
        columns: ['id'],
        where: "name LIKE ? AND group_name = ''",
        whereArgs: ['$namePrefix%'],
      );
      for (final d in decks) {
        final id = d['id'] as int;
        // Bộ nào đã có tiến độ học hoặc từ yêu thích thì giữ nguyên.
        final touched = await txn.query(
          DatabaseHelper.tableWords,
          columns: ['id'],
          where: 'deck_id = ? AND (repetitions > 0 OR is_favorite = 1)',
          whereArgs: [id],
          limit: 1,
        );
        if (touched.isNotEmpty) continue;
        await txn.delete(DatabaseHelper.tableDecks, where: 'id = ?', whereArgs: [id]);
        removed++;
      }
    });
    return removed;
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
          where: 'name = ? AND group_name = ?',
          whereArgs: [b.deck.name, b.deck.groupName],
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
