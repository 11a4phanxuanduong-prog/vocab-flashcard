import '../database/database_helper.dart';
import '../models/quiz_models.dart';
import '../models/word.dart';
import 'quiz_repository.dart';

class SqliteQuizRepository implements QuizRepository {
  SqliteQuizRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<Word>> getWordsForQuiz({int? deckId, String? groupName, String? topic}) async {
    final db = await _helper.database;
    String? where;
    List<Object?>? args;
    if (deckId != null) {
      where = 'deck_id = ?';
      args = [deckId];
    } else if (groupName != null) {
      final hasTopic = topic != null && topic.isNotEmpty;
      where = 'deck_id IN (SELECT id FROM ${DatabaseHelper.tableDecks} '
          'WHERE group_name = ?${hasTopic ? ' AND topic = ?' : ''})';
      args = [groupName, if (hasTopic) topic];
    }
    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: where,
      whereArgs: args,
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<void> saveResult(QuizResult result) async {
    final db = await _helper.database;
    await db.insert(DatabaseHelper.tableQuizResults, result.toMap());
  }

  @override
  Future<List<QuizResult>> getHistory({int limit = 20}) async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.tableQuizResults,
      orderBy: 'taken_at DESC',
      limit: limit,
    );
    return rows.map(QuizResult.fromMap).toList();
  }

  @override
  Future<void> clearHistory() async {
    final db = await _helper.database;
    await db.delete(DatabaseHelper.tableQuizResults);
  }
}
