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
}
