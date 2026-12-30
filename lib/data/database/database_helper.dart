import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Quản lý kết nối SQLite: tạo bảng, nâng cấp lược đồ và tách tệp theo tài khoản.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  /// Tệp chung của các bản cũ, khi mọi tài khoản trên máy còn dùng một kho.
  static const String _sharedDbName = 'vocab_flashcard.db';
  static const int _dbVersion = 4;

  static const String tableDecks = 'decks';
  static const String tableWords = 'words';
  static const String tableStudyLogs = 'study_logs';
  static const String tableQuizResults = 'quiz_results';

  Future<Database>? _opening;

  /// Chưa đăng nhập thì dùng kho tạm trong bộ nhớ, không ghi gì xuống máy.
  Future<Database> get database => _opening ??= _open(inMemoryDatabasePath);

  /// Đổi sang kho của tài khoản [uid] (null: kho tạm khi đã đăng xuất).
  /// Trả về true nếu tài khoản này vừa nhận kho chung của bản cũ.
  Future<bool> useAccount(String? uid) async {
    final previous = _opening;
    var adopted = false;
    // Gán ngay để truy vấn mới phải chờ kho mới, không chạm vào kho cũ.
    final opening = _opening = () async {
      // Đóng kho cũ trước: mở lại cùng một tệp khi chưa đóng sẽ nhận về chính kết nối cũ.
      try {
        await (await previous)?.close();
      } catch (_) {}
      if (uid == null) return _open(inMemoryDatabasePath);
      final dir = await getDatabasesPath();
      final path = p.join(dir, 'vocab_flashcard_$uid.db');
      adopted = await _adoptSharedFile(p.join(dir, _sharedDbName), path);
      return _open(path);
    }();
    try {
      await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
    return adopted;
  }

  /// Tài khoản đăng nhập đầu tiên sau khi cập nhật nhận kho chung của bản cũ.
  static Future<bool> _adoptSharedFile(String shared, String target) async {
    if (!await File(shared).exists() || await File(target).exists()) return false;
    // Mở rồi đóng để SQLite gộp nốt các tệp nhật ký trước khi đổi tên.
    await (await openDatabase(shared)).close();
    await File(shared).rename(target);
    return true;
  }

  Future<Database> _open(String path) async {
    return openDatabase(
      path,
      version: _dbVersion,
      // Hai kho tạm liên tiếp không được dùng chung một kết nối.
      singleInstance: path != inMemoryDatabasePath,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableDecks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        color INTEGER NOT NULL DEFAULT 0,
        language TEXT NOT NULL DEFAULT 'en-US',
        group_name TEXT NOT NULL DEFAULT '',
        topic TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $tableWords (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        deck_id INTEGER NOT NULL,
        word TEXT NOT NULL,
        phonetic TEXT NOT NULL DEFAULT '',
        part_of_speech TEXT NOT NULL DEFAULT '',
        meaning TEXT NOT NULL,
        example TEXT NOT NULL DEFAULT '',
        image_path TEXT,
        note TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        mastery INTEGER NOT NULL DEFAULT 0,
        ease_factor REAL NOT NULL DEFAULT 2.5,
        interval_days INTEGER NOT NULL DEFAULT 0,
        repetitions INTEGER NOT NULL DEFAULT 0,
        next_review INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (deck_id) REFERENCES $tableDecks (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX idx_words_deck ON $tableWords (deck_id)');

    await _createHistoryTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createHistoryTables(db);
    }
    if (oldVersion < 3) {
      // Nhóm lớn cho bộ từ (phiên bản 3). Đưa các bộ Oxford đã nạp vào đúng nhóm.
      await db.execute(
        "ALTER TABLE $tableDecks ADD COLUMN group_name TEXT NOT NULL DEFAULT ''",
      );
      for (final level in ['A1', 'A2', 'B1', 'B2']) {
        await db.update(
          tableDecks,
          {'group_name': 'Từ vựng $level'},
          where: 'name = ?',
          whereArgs: ['Oxford 3000 - $level'],
        );
      }
    }
    if (oldVersion < 4) {
      // Chủ đề nhỏ cho bộ từ (phiên bản 4): nhóm › chủ đề › bài.
      await db.execute(
        "ALTER TABLE $tableDecks ADD COLUMN topic TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  /// Bảng lịch sử học và lịch sử quiz (thêm ở phiên bản 2).
  /// word_id/deck_id không đặt khóa ngoại để lịch sử vẫn còn khi xóa từ/bộ từ.
  Future<void> _createHistoryTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableStudyLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        word_id INTEGER NOT NULL,
        deck_id INTEGER NOT NULL,
        rating INTEGER NOT NULL,
        source TEXT NOT NULL,
        studied_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_logs_time ON $tableStudyLogs (studied_at)',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableQuizResults (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        deck_id INTEGER,
        deck_name TEXT NOT NULL,
        mode TEXT NOT NULL,
        total INTEGER NOT NULL,
        correct INTEGER NOT NULL,
        taken_at INTEGER NOT NULL
      )
    ''');
  }
}
