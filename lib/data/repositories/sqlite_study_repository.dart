import '../../core/utils/sm2.dart';
import '../database/database_helper.dart';
import '../models/word.dart';
import 'study_repository.dart';

class SqliteStudyRepository implements StudyRepository {
  SqliteStudyRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<Word>> getDueWords({int? deckId, required DateTime before}) async {
    final db = await _helper.database;
    final where = StringBuffer('next_review IS NOT NULL AND next_review <= ?');
    final args = <Object?>[before.millisecondsSinceEpoch];
    if (deckId != null) {
      where.write(' AND deck_id = ?');
      args.add(deckId);
    }
    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: where.toString(),
      whereArgs: args,
      orderBy: 'next_review ASC, id ASC',
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<List<Word>> getNewWords({int? deckId, required int limit}) async {
    if (limit <= 0) return [];
    final db = await _helper.database;
    final where = StringBuffer('next_review IS NULL');
    final args = <Object?>[];
    if (deckId != null) {
      where.write(' AND deck_id = ?');
      args.add(deckId);
    }
    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: where.toString(),
      whereArgs: args,
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<int> countDue({int? deckId, required DateTime before}) async {
    final db = await _helper.database;
    final args = <Object?>[before.millisecondsSinceEpoch];
    var sql =
        'SELECT COUNT(*) AS c FROM ${DatabaseHelper.tableWords} WHERE next_review IS NOT NULL AND next_review <= ?';
    if (deckId != null) {
      sql += ' AND deck_id = ?';
      args.add(deckId);
    }
    final rows = await db.rawQuery(sql, args);
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<int> countNew({int? deckId}) async {
    final db = await _helper.database;
    final args = <Object?>[];
    var sql =
        'SELECT COUNT(*) AS c FROM ${DatabaseHelper.tableWords} WHERE next_review IS NULL';
    if (deckId != null) {
      sql += ' AND deck_id = ?';
      args.add(deckId);
    }
    final rows = await db.rawQuery(sql, args);
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<void> applyReview(
    Word updated, {
    required int rating,
    required String source,
    required DateTime at,
  }) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.update(
        DatabaseHelper.tableWords,
        {
          'repetitions': updated.repetitions,
          'ease_factor': updated.easeFactor,
          'interval_days': updated.intervalDays,
          'next_review': updated.nextReview?.millisecondsSinceEpoch,
          'mastery': updated.mastery,
        },
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      await txn.insert(DatabaseHelper.tableStudyLogs, {
        'word_id': updated.id,
        'deck_id': updated.deckId,
        'rating': rating,
        'source': source,
        'studied_at': at.millisecondsSinceEpoch,
      });
    });
  }

  static const String _dayExpr =
      "strftime('%Y-%m-%d', studied_at / 1000, 'unixepoch', 'localtime')";

  @override
  Future<int> countStudiedOn(DateTime day) async {
    final db = await _helper.database;
    final key =
        '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final rows = await db.rawQuery(
      'SELECT COUNT(DISTINCT word_id) AS c FROM ${DatabaseHelper.tableStudyLogs} WHERE $_dayExpr = ?',
      [key],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  @override
  Future<Map<DateTime, int>> dailyWordCounts({required DateTime since}) async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
      'SELECT $_dayExpr AS d, COUNT(DISTINCT word_id) AS c '
      'FROM ${DatabaseHelper.tableStudyLogs} WHERE studied_at >= ? GROUP BY d',
      [since.millisecondsSinceEpoch],
    );
    final result = <DateTime, int>{};
    for (final r in rows) {
      final parts = (r['d'] as String).split('-');
      final date = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      result[date] = (r['c'] as int?) ?? 0;
    }
    return result;
  }

  @override
  Future<List<int>> masteryCounts() async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
      'SELECT mastery, COUNT(*) AS c FROM ${DatabaseHelper.tableWords} GROUP BY mastery',
    );
    final counts = [0, 0, 0];
    for (final r in rows) {
      final m = (r['mastery'] as int?) ?? 0;
      if (m >= 0 && m < 3) counts[m] = (r['c'] as int?) ?? 0;
    }
    return counts;
  }

  @override
  Future<ContinueLesson?> continueLearning() async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
      'SELECT d.group_name AS g, d.topic AS t, COUNT(w.id) AS total, '
      'SUM(CASE WHEN w.next_review IS NOT NULL THEN 1 ELSE 0 END) AS studied '
      'FROM ${DatabaseHelper.tableDecks} d '
      'JOIN ${DatabaseHelper.tableWords} w ON w.deck_id = d.id '
      "WHERE d.topic <> '' "
      'GROUP BY d.group_name, d.topic '
      'HAVING studied < total '
      'ORDER BY (studied > 0) DESC, studied DESC, d.group_name, d.topic '
      'LIMIT 1',
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    final lesson = await db.rawQuery(
      'SELECT d.id AS id FROM ${DatabaseHelper.tableDecks} d '
      'WHERE d.group_name = ? AND d.topic = ? AND EXISTS ('
      'SELECT 1 FROM ${DatabaseHelper.tableWords} w '
      'WHERE w.deck_id = d.id AND w.next_review IS NULL) '
      'ORDER BY d.id LIMIT 1',
      [r['g'], r['t']],
    );
    if (lesson.isEmpty) return null;
    return ContinueLesson(
      deckId: lesson.first['id'] as int,
      groupName: (r['g'] as String?) ?? '',
      topic: (r['t'] as String?) ?? '',
      studied: (r['studied'] as int?) ?? 0,
      total: (r['total'] as int?) ?? 0,
    );
  }

  @override
  Future<List<Word>> getReviewWords({int limit = 300}) async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.tableWords,
      where: 'next_review IS NOT NULL',
      orderBy: 'next_review ASC, id ASC',
      limit: limit,
    );
    return rows.map(Word.fromMap).toList();
  }

  @override
  Future<List<HardWord>> getHardWords({int minWrong = 2, int limit = 50}) async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
      'SELECT w.*, COUNT(l.id) AS wrong_count '
      'FROM ${DatabaseHelper.tableStudyLogs} l '
      'JOIN ${DatabaseHelper.tableWords} w ON w.id = l.word_id '
      'WHERE l.rating = ? AND w.mastery < ? '
      'GROUP BY w.id HAVING COUNT(l.id) >= ? '
      'ORDER BY wrong_count DESC, MAX(l.studied_at) DESC LIMIT ?',
      [ReviewRating.forgot, MasteryLevel.mastered, minWrong, limit],
    );
    return [
      for (final r in rows) HardWord(Word.fromMap(r), (r['wrong_count'] as int?) ?? 0),
    ];
  }

  @override
  Future<void> markMemorized(int wordId, DateTime now) async {
    final db = await _helper.database;
    final next = DateTime(now.year, now.month, now.day + 30);
    await db.rawUpdate(
      'UPDATE ${DatabaseHelper.tableWords} SET mastery = ?, '
      'repetitions = MAX(repetitions, 3), interval_days = MAX(interval_days, 30), '
      'next_review = ? WHERE id = ?',
      [MasteryLevel.mastered, next.millisecondsSinceEpoch, wordId],
    );
  }
}
