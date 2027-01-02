import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/utils/quiz_builder.dart';
import '../../core/utils/sm2.dart';
import '../../data/models/word.dart';
import '../../data/models/quiz_models.dart';
import '../../data/repositories/quiz_repository.dart';
import '../../data/repositories/study_repository.dart';
import '../../data/services/reminder_service.dart';
import 'progress_tracker.dart';

class QuizProvider extends ChangeNotifier {
  QuizProvider({
    required QuizRepository quizRepository,
    required StudyRepository studyRepository,
    required ProgressTracker tracker,
    required ReminderService reminders,
    Random? random,
    DateTime Function()? clock,
  })  : _quizzes = quizRepository,
        _study = studyRepository,
        _tracker = tracker,
        _reminders = reminders,
        _random = random ?? Random(),
        _clock = clock ?? DateTime.now;

  static const List<int> countOptions = [5, 10, 20];

  final QuizRepository _quizzes;
  final StudyRepository _study;
  final ProgressTracker _tracker;
  final ReminderService _reminders;
  final Random _random;
  final DateTime Function() _clock;

  bool _disposed = false;

  // ---- Thiết lập
  int? deckId;
  String? groupName;
  String? topic;
  String deckName = 'Tất cả bộ từ';
  QuizMode mode = QuizMode.chooseMeaning;
  int count = 10;
  String? setupError;
  List<QuizResult> history = [];

  /// Bỏ phạm vi và bài đang làm khi đổi tài khoản.
  void reset() {
    _questions = [];
    _answers.clear();
    _index = 0;
    _finished = false;
    _result = null;
    history = [];
    setupError = null;
    setDeck(null, 'Tất cả bộ từ');
  }

  /// Chọn một bộ cụ thể (bộ của người dùng) hoặc tất cả bộ từ khi [id] null.
  void setDeck(int? id, String name) {
    deckId = id;
    groupName = null;
    topic = null;
    deckName = name;
    _safeNotify();
  }

  /// Chọn cả một nhóm cấp độ ([group]), có thể thu hẹp theo chủ đề [topicName].
  void setGroup(String group, {String? topicName}) {
    deckId = null;
    groupName = group;
    topic = (topicName == null || topicName.isEmpty) ? null : topicName;
    deckName = topic == null ? group : '$group › $topic';
    _safeNotify();
  }

  void setMode(QuizMode value) {
    mode = value;
    _safeNotify();
  }

  void setCount(int value) {
    count = value;
    _safeNotify();
  }

  Future<void> loadHistory() async {
    try {
      history = await _quizzes.getHistory(limit: 20);
    } catch (_) {
      history = [];
    }
    _safeNotify();
  }

  Future<void> clearHistory() async {
    await _quizzes.clearHistory();
    await loadHistory();
  }

  // ---- Phiên làm bài
  List<QuizQuestion> _questions = [];
  final List<QuizAnswerRecord> _answers = [];
  int _index = 0;
  bool _finished = false;
  QuizResult? _result;

  List<QuizQuestion> get questions => _questions;
  List<QuizAnswerRecord> get answers => List.unmodifiable(_answers);
  int get index => _index;
  bool get isFinished => _finished;
  QuizResult? get result => _result;
  QuizQuestion? get current =>
      _index < _questions.length ? _questions[_index] : null;

  /// Đã trả lời câu hiện tại (đang hiện đáp án đúng/sai).
  bool get isAnswered => _answers.length > _index;
  QuizAnswerRecord? get currentAnswer => isAnswered ? _answers[_index] : null;
  int get correctCount => _answers.where((a) => a.isCorrect).length;

  Future<bool> start() async {
    setupError = null;
    try {
      final pool = await _quizzes.getWordsForQuiz(
        deckId: deckId,
        groupName: groupName,
        topic: topic,
      );
      if (pool.isEmpty) {
        setupError = 'Chưa có từ nào để kiểm tra. Hãy thêm từ vựng trước.';
        _safeNotify();
        return false;
      }
      final needsChoices = mode == QuizMode.chooseMeaning ||
          mode == QuizMode.chooseWord ||
          mode == QuizMode.matching;
      if (needsChoices && pool.length < QuizBuilder.minWordsForChoices) {
        setupError =
            'Dạng trắc nghiệm cần ít nhất ${QuizBuilder.minWordsForChoices} từ. '
            'Hãy thêm từ hoặc chọn dạng điền từ.';
        _safeNotify();
        return false;
      }
      _questions = QuizBuilder.build(
        pool: pool,
        // Từ đồng nghĩa có thể nằm ngoài phạm vi ra đề.
        synonymPool: mode == QuizMode.typeWord ? await _quizzes.getWordsForQuiz() : null,
        mode: mode,
        count: count,
        random: _random,
      );
    } catch (_) {
      setupError = 'Không tạo được đề. Vui lòng thử lại.';
      _safeNotify();
      return false;
    }

    _answers.clear();
    _index = 0;
    _finished = false;
    _result = null;
    _safeNotify();
    return true;
  }

  /// Chấm câu hiện tại, cập nhật mức độ nhớ (SM-2) và lịch sử học.
  Future<void> submit(String given) async {
    final q = current;
    if (q == null || isAnswered) return;

    final correct = QuizBuilder.isCorrect(q, given);
    _answers.add(QuizAnswerRecord(question: q, given: given, isCorrect: correct));
    _safeNotify();

    final now = _clock();
    final rating = correct ? ReviewRating.good : ReviewRating.forgot;
    try {
      await _recordAnswer(q.word, rating, now);
    } catch (_) {
      // Không chặn người dùng nếu lưu lịch sử lỗi.
    }
  }

  /// Luôn ghi lịch sử học, nhưng chỉ đổi lịch ôn SM-2 khi từ đã đến hạn:
  /// làm quiz với từ chưa học hoặc chưa đến hạn không được đẩy lịch ôn đi xa.
  Future<void> _recordAnswer(Word word, int rating, DateTime now) {
    final endOfToday = DateTime(now.year, now.month, now.day + 1);
    final due = word.nextReview != null && word.nextReview!.isBefore(endOfToday);
    return _study.applyReview(
      due ? Sm2.apply(word, rating, now) : word,
      rating: rating,
      source: 'quiz',
      at: now,
    );
  }

  /// Dạng ghép cặp: câu chỉ đúng khi ghép không sai lần nào, nhưng lịch sử học
  /// chỉ ghi "Quên" cho những từ nằm trong [wrongIds] (từ bị ghép nhầm).
  Future<void> submitMatching({required Set<int> wrongIds}) async {
    final q = current;
    if (q == null || isAnswered) return;

    final perfect = wrongIds.isEmpty;
    _answers.add(QuizAnswerRecord(
      question: q,
      given: perfect ? 'matched' : 'mistakes',
      isCorrect: perfect,
    ));
    _safeNotify();

    final now = _clock();
    for (final w in q.pairs) {
      final rating = wrongIds.contains(w.id) ? ReviewRating.forgot : ReviewRating.good;
      try {
        await _recordAnswer(w, rating, now);
      } catch (_) {}
    }
  }

  /// Sang câu tiếp theo; hết đề thì lưu kết quả.
  Future<void> next() async {
    if (!isAnswered) return;
    _index++;
    if (_index < _questions.length) {
      _safeNotify();
      return;
    }

    _finished = true;
    _result = QuizResult(
      deckId: deckId,
      deckName: deckName,
      mode: mode,
      total: _questions.length,
      correct: correctCount,
      takenAt: _clock(),
    );
    _safeNotify();

    try {
      await _quizzes.saveResult(_result!);
      await loadHistory();
    } catch (_) {}
    _tracker.bump();
    await _reminders.reschedule();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
