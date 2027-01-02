import 'dart:async';

import 'package:vocab_flashcard/app_providers.dart';
import 'package:vocab_flashcard/core/utils/stats_calculator.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/deck_backup.dart';
import 'package:vocab_flashcard/data/models/quiz_models.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/data/repositories/backup_repository.dart';
import 'package:vocab_flashcard/data/repositories/quiz_repository.dart';
import 'package:vocab_flashcard/data/repositories/settings_repository.dart';
import 'package:vocab_flashcard/data/repositories/study_repository.dart';
import 'package:vocab_flashcard/data/services/auth_service.dart';
import 'package:vocab_flashcard/data/services/cloud_sync_service.dart';
import 'package:vocab_flashcard/data/services/image_service.dart';
import 'package:vocab_flashcard/data/services/reminder_service.dart';
import 'package:vocab_flashcard/data/services/tts_service.dart';

import 'fake_repositories.dart';

class _Log {
  _Log(this.wordId, this.rating, this.at);

  final int wordId;
  final int rating;
  final DateTime at;
}

class FakeStudyRepository implements StudyRepository {
  FakeStudyRepository(this.words);

  final FakeWordRepository words;
  final List<_Log> _logs = [];

  List<Word> _filter(int? deckId) =>
      words.items.where((w) => deckId == null || w.deckId == deckId).toList();

  @override
  Future<List<Word>> getDueWords({int? deckId, required DateTime before}) async {
    final list = _filter(deckId)
        .where((w) => w.nextReview != null && !w.nextReview!.isAfter(before))
        .toList()
      ..sort((a, b) => a.nextReview!.compareTo(b.nextReview!));
    return list;
  }

  @override
  Future<List<Word>> getNewWords({int? deckId, required int limit}) async =>
      _filter(deckId).where((w) => w.nextReview == null).take(limit).toList();

  @override
  Future<ContinueLesson?> continueLearning() async => null;

  @override
  Future<List<Word>> getReviewWords({int limit = 300}) async =>
      (words.items.where((w) => w.nextReview != null).toList()
            ..sort((a, b) => a.nextReview!.compareTo(b.nextReview!)))
          .take(limit)
          .toList();

  @override
  Future<List<HardWord>> getHardWords({int minWrong = 2, int limit = 50}) async {
    final wrong = <int, int>{};
    for (final l in _logs.where((l) => l.rating == 0)) {
      wrong[l.wordId] = (wrong[l.wordId] ?? 0) + 1;
    }
    return ([
      for (final w in words.items)
        if ((wrong[w.id] ?? 0) >= minWrong && w.mastery != MasteryLevel.mastered)
          HardWord(w, wrong[w.id]!),
    ]..sort((a, b) => b.wrongCount.compareTo(a.wrongCount)))
        .take(limit)
        .toList();
  }

  @override
  Future<void> markMemorized(int wordId, DateTime now) async {
    final i = words.items.indexWhere((w) => w.id == wordId);
    if (i < 0) return;
    words.items[i] = words.items[i].copyWith(
      mastery: MasteryLevel.mastered,
      intervalDays: 30,
      nextReview: DateTime(now.year, now.month, now.day + 30),
    );
  }

  @override
  Future<int> countDue({int? deckId, required DateTime before}) async =>
      (await getDueWords(deckId: deckId, before: before)).length;

  @override
  Future<int> countNew({int? deckId}) async =>
      _filter(deckId).where((w) => w.nextReview == null).length;

  @override
  Future<void> applyReview(
    Word updated, {
    required int rating,
    required String source,
    required DateTime at,
  }) async {
    final i = words.items.indexWhere((w) => w.id == updated.id);
    if (i >= 0) words.items[i] = updated;
    _logs.add(_Log(updated.id!, rating, at));
  }

  @override
  Future<int> countStudiedOn(DateTime day) async => _logs
      .where((l) => StatsCalculator.dateOnly(l.at) == StatsCalculator.dateOnly(day))
      .map((l) => l.wordId)
      .toSet()
      .length;

  @override
  Future<Map<DateTime, int>> dailyWordCounts({required DateTime since}) async {
    final byDay = <DateTime, Set<int>>{};
    for (final l in _logs.where((l) => !l.at.isBefore(since))) {
      byDay.putIfAbsent(StatsCalculator.dateOnly(l.at), () => {}).add(l.wordId);
    }
    return byDay.map((k, v) => MapEntry(k, v.length));
  }

  @override
  Future<List<int>> masteryCounts() async {
    final counts = [0, 0, 0];
    for (final w in words.items) {
      counts[w.mastery]++;
    }
    return counts;
  }
}

class FakeQuizRepository implements QuizRepository {
  FakeQuizRepository(this.words, {this.decks});

  final FakeWordRepository words;

  /// Danh sách bộ từ để lọc theo nhóm/chủ đề (tùy chọn).
  final List<Deck> Function()? decks;
  final List<QuizResult> results = [];

  @override
  Future<List<Word>> getWordsForQuiz({int? deckId, String? groupName, String? topic}) async {
    if (deckId != null) return words.items.where((w) => w.deckId == deckId).toList();
    if (groupName == null) return words.items.toList();
    final ids = {
      for (final d in (decks?.call() ?? const <Deck>[]))
        if (d.groupName == groupName && (topic == null || d.topic == topic)) d.id,
    };
    return words.items.where((w) => ids.contains(w.deckId)).toList();
  }

  @override
  Future<void> saveResult(QuizResult result) async => results.insert(0, result);

  @override
  Future<List<QuizResult>> getHistory({int limit = 20}) async =>
      results.take(limit).toList();

  @override
  Future<void> clearHistory() async => results.clear();
}

class FakeBackupRepository implements BackupRepository {
  List<DeckBackup> stored = [];

  @override
  Future<List<DeckBackup>> exportAll() async => stored;

  @override
  Future<HistoryBackup> exportHistory() async => history;

  @override
  Future<void> replaceAll(List<DeckBackup> data, {HistoryBackup? history}) async {
    stored = data;
    if (history != null) this.history = history;
  }

  HistoryBackup history = const HistoryBackup();
}

/// Đám mây giả: giữ một bản sao lưu trong bộ nhớ.
class FakeCloudSync implements CloudSyncService {
  CloudBackupInfo? stored;
  int backups = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<CloudBackupInfo?> currentBackup(String uid) async => stored;

  @override
  Future<int> backup(String uid, {required String backupId}) async {
    backups++;
    stored = CloudBackupInfo(id: backupId, at: DateTime(2026, 12, 9), deckCount: 1);
    return 1;
  }

  @override
  Future<int> restore(String uid) async => 1;
}

/// Dịch vụ đăng nhập giả: có thể bắt đầu ở trạng thái đã hoặc chưa đăng nhập.
class FakeAuthService implements AuthService {
  FakeAuthService({
    bool signedIn = true,
    this.available = true,
    this.failWith,
    this.uidOf,
  })
      : _user = signedIn ? const AppUser(uid: 'u1', email: 'hocvien@gmail.com') : null;

  AppUser? _user;
  final bool available;
  final String? failWith;

  /// Cho mỗi email một mã tài khoản riêng, mặc định luôn là 'u1'.
  final String Function(String email)? uidOf;
  int googleCalls = 0;
  final _changes = StreamController<AppUser?>.broadcast();

  @override
  bool get isAvailable => available;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get userChanges => _changes.stream;

  @override
  Future<AppUser> signInWithGoogle() async {
    googleCalls++;
    if (failWith != null) throw AuthException(failWith!);
    _user = const AppUser(uid: 'u1', email: 'hocvien@gmail.com');
    _changes.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    if (failWith != null) throw AuthException(failWith!);
    _user = AppUser(uid: uidOf?.call(email) ?? 'u1', email: email);
    _changes.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signUpWithEmail(String email, String password, String name) async {
    if (failWith != null) throw AuthException(failWith!);
    _user = AppUser(uid: 'u1', email: email, displayName: name);
    _changes.add(_user);
    return _user!;
  }

  final List<String> resetEmails = [];

  @override
  Future<void> sendPasswordReset(String email) async {
    if (failWith != null) throw AuthException(failWith!);
    resetEmails.add(email);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> updateDisplayName(String name) async {}
}

class FakeReminderService implements ReminderService {
  int rescheduleCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> reschedule() async => rescheduleCount++;

  final List<int> streakNotifications = [];

  @override
  Future<void> notifyStreak(int days) async => streakNotifications.add(days);
}

class FakeImageService implements ImageService {
  @override
  Future<String?> pickAndSave({String prefix = 'img'}) async => null;
}

class FakeTts extends TtsService {
  final List<String> spoken = [];

  @override
  Future<bool> speak(
    String text, {
    String language = 'en-US',
    double rate = 0.45,
    double pitch = 1.0,
    bool wait = false,
  }) async {
    spoken.add(text);
    return true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

/// Bộ phụ thuộc giả cho test.
class TestEnv {
  TestEnv({List<Deck>? decks, bool signedIn = true, this.authAvailable = true}) {
    deckRepository = FakeDeckRepository(words, decks: decks);
    studyRepository = FakeStudyRepository(words);
    quizRepository = FakeQuizRepository(words, decks: () => deckRepository.decks);
    auth = FakeAuthService(signedIn: signedIn, available: authAvailable);
  }

  final FakeWordRepository words = FakeWordRepository();
  late final FakeDeckRepository deckRepository;
  late final FakeStudyRepository studyRepository;
  late final FakeQuizRepository quizRepository;
  late FakeAuthService auth;
  final bool authAvailable;
  final FakeReminderService reminders = FakeReminderService();
  final FakeBackupRepository backups = FakeBackupRepository();

  AppDependencies deps() => AppDependencies(
        settingsRepository: SettingsRepository(),
        deckRepository: deckRepository,
        wordRepository: words,
        studyRepository: studyRepository,
        quizRepository: quizRepository,
        backupRepository: backups,
        authService: auth,
        syncService: NoopCloudSyncService(),
        reminderService: reminders,
        imageService: FakeImageService(),
        ttsService: FakeTts(),
      );
}
