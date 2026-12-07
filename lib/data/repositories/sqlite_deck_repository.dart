import '../database/database_helper.dart';
import '../models/deck.dart';
import 'deck_repository.dart';

class SqliteDeckRepository implements DeckRepository {
  SqliteDeckRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<Deck>> getAll() async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT d.*,
             (SELECT COUNT(*) FROM ${DatabaseHelper.tableWords} w
               WHERE w.deck_id = d.id) AS word_count
      FROM ${DatabaseHelper.tableDecks} d
      ORDER BY d.created_at DESC, d.id DESC
    ''');
    return rows.map(Deck.fromMap).toList();
  }

  @override
  Future<int> insert(Deck deck) async {
    final db = await _helper.database;
    return db.insert(DatabaseHelper.tableDecks, deck.toMap());
  }

  @override
  Future<void> update(Deck deck) async {
    final db = await _helper.database;
    await db.update(
      DatabaseHelper.tableDecks,
      deck.toMap(),
      where: 'id = ?',
      whereArgs: [deck.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete(DatabaseHelper.tableDecks, where: 'id = ?', whereArgs: [id]);
  }
}
