import '../database/database_helper.dart';
import '../models/word.dart';
import 'word_repository.dart';

class SqliteWordRepository implements WordRepository {
  SqliteWordRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<Word>> getByDeck(
    int deckId, {
    String query = '',
    int? mastery,
    bool favoriteOnly = false,
  }) async {
    final db = await _helper.database;
    final where = <String>['deck_id = ?'];
    final args = <Object?>[deckId];

    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(word LIKE ? OR meaning LIKE ?)');
      args
        ..add('%$q%')
        ..add('%$q%');
    }
    if (mastery != null) {
      where.add('mastery = ?');
      args.add(mastery);
    }
    if (favoriteOnly) {
      where.add('is_favorite = 1');
    }

    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'word COLLATE NOCASE ASC',
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<List<Word>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: 'word LIKE ? OR meaning LIKE ?',
      whereArgs: ['%$q%', '%$q%'],
      orderBy: 'word COLLATE NOCASE ASC',
      limit: 30,
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<int> insert(Word word) async {
    final db = await _helper.database;
    return db.insert(DatabaseHelper.tableWords, word.toMap());
  }

  @override
  Future<void> update(Word word) async {
    final db = await _helper.database;
    await db.update(
      DatabaseHelper.tableWords,
      word.toMap(),
      where: 'id = ?',
      whereArgs: [word.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete(DatabaseHelper.tableWords, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> setFavorite(int id, bool value) async {
    final db = await _helper.database;
    await db.update(
      DatabaseHelper.tableWords,
      {'is_favorite': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
