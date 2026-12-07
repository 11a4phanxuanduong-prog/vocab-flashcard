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
  Future<void> replaceAll(List<DeckBackup> data) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.tableWords);
      await txn.delete(DatabaseHelper.tableDecks);

      for (final b in data) {
        final deckMap = b.deck.toMap()..remove('id');
        final deckId = await txn.insert(DatabaseHelper.tableDecks, deckMap);

        final batch = txn.batch();
        for (final w in b.words) {
          final m = w.toMap()
            ..remove('id')
            ..['deck_id'] = deckId
            ..['image_path'] = null; // ảnh chỉ nằm trên máy, không đồng bộ
          batch.insert(DatabaseHelper.tableWords, m);
        }
        await batch.commit(noResult: true);
      }
    });
  }
}
