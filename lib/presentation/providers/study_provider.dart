import 'package:flutter/foundation.dart';

import '../../core/utils/sm2.dart';
import '../../data/models/word.dart';
import '../../data/repositories/study_repository.dart';
import '../../data/services/reminder_service.dart';
import 'progress_tracker.dart';

/// Tóm tắt hôm nay (số từ cần ôn / từ mới) và một phiên học flashcard.
class StudyProvider extends ChangeNotifier {
  StudyProvider({
    required StudyRepository repository,
    required ProgressTracker tracker,
    required ReminderService reminders,
    required int Function() dailyGoal,
    DateTime Function()? clock,
  })  : _repository = repository,
        _tracker = tracker,
        _reminders = reminders,
        _dailyGoal = dailyGoal,
        _clock = clock ?? DateTime.now {
    _tracker.addListener(refresh);
  }

  final StudyRepository _repository;
  final ProgressTracker _tracker;
  final ReminderService _reminders;
  final int Function() _dailyGoal;
  final DateTime Function() _clock;

  bool _disposed = false;

  // ---- Tóm tắt
  int? _deckId;
  ContinueLesson? _continue;
  int _dueCount = 0;
  int _newCount = 0;
  int _todayCount = 0;
  bool _isLoading = true;
  String? _error;

  int? get deckId => _deckId;
  int get dueCount => _dueCount;
  ContinueLesson? get continueLesson => _continue;

  /// Số từ mới sẽ học hôm nay (giới hạn bởi mục tiêu mỗi ngày).
  int get newCount => _newCount < _dailyGoal() ? _newCount : _dailyGoal();
  int get todayCount => _todayCount;
  int get goal => _dailyGoal();
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalToStudy => _dueCount + newCount;

  DateTime get _endOfToday {
    final n = _clock();
    return DateTime(n.year, n.month, n.day + 1).subtract(const Duration(milliseconds: 1));
  }

  Future<void> refresh() async {
    try {
      _dueCount = await _repository.countDue(deckId: _deckId, before: _endOfToday);
      _newCount = await _repository.countNew(deckId: _deckId);
      _todayCount = await _repository.countStudiedOn(_clock());
      _continue = await _repository.continueLearning();
      _error = null;
    } catch (_) {
      _error = 'Không tải được dữ liệu học. Vui lòng thử lại.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void selectDeck(int? id) {
    if (id == _deckId) return;
    _deckId = id;
    refresh();
  }

  // ---- Phiên học
  List<Word> _queue = [];
  int _initialCount = 0;
  int _completed = 0;
  bool _started = false;
  final List<int> _ratingCounts = [0, 0, 0, 0];
  String? _sessionError;

  Word? get current => _queue.isEmpty ? null : _queue.first;
  int get remaining => _queue.length;
  bool get isSessionFinished => _started && _queue.isEmpty;
  int get sessionTotal => _initialCount;
  int get sessionCompleted => _completed;
  List<int> get ratingCounts => List.unmodifiable(_ratingCounts);
  String? get sessionError => _sessionError;
  double get sessionProgress =>
      _initialCount == 0 ? 0 : _completed / _initialCount;

  /// Số ngày ôn lại nếu chọn [rating] cho thẻ hiện tại (hiển thị gợi ý trên nút).
  int previewDays(int rating) {
    final w = current;
    if (w == null) return 0;
    return Sm2.review(w, rating, _clock()).intervalDays;
  }

  /// Tạo hàng đợi: từ đến hạn trước, sau đó từ mới. false nếu không có thẻ nào.
  Future<bool> startSession() async {
    try {
      final due = await _repository.getDueWords(deckId: _deckId, before: _endOfToday);
      final fresh = await _repository.getNewWords(deckId: _deckId, limit: _dailyGoal());
      _queue = [...due, ...fresh];
    } catch (_) {
      _queue = [];
      _sessionError = 'Không tải được thẻ. Vui lòng thử lại.';
      _safeNotify();
      return false;
    }
    _initialCount = _queue.length;
    _completed = 0;
    _started = _queue.isNotEmpty;
    _ratingCounts.fillRange(0, 4, 0);
    _sessionError = null;
    _safeNotify();
    return _queue.isNotEmpty;
  }

  /// Ghi nhận đánh giá cho thẻ hiện tại, cập nhật SM-2 và chuyển thẻ.
  Future<bool> rate(int rating) async {
    final word = current;
    if (word == null) return false;

    final now = _clock();
    final updated = Sm2.apply(word, rating, now);
    try {
      await _repository.applyReview(
        updated,
        rating: rating,
        source: 'flashcard',
        at: now,
      );
    } catch (_) {
      _sessionError = 'Không lưu được kết quả. Vui lòng thử lại.';
      _safeNotify();
      return false;
    }

    _sessionError = null;
    _queue.removeAt(0);
    _ratingCounts[rating]++;
    if (rating == ReviewRating.forgot) {
      _queue.add(updated); // gặp lại ở cuối phiên
    } else {
      _completed++;
    }
    _safeNotify();

    if (_queue.isEmpty) {
      _tracker.bump(); // làm mới tóm tắt + thống kê
      await _reminders.reschedule();
    }
    return true;
  }

  /// Rời phiên giữa chừng (kết quả đã học vẫn được giữ).
  void endSession() {
    final alreadyReported = isSessionFinished; // đã bump khi học xong thẻ cuối
    final hadProgress = _ratingCounts.any((c) => c > 0);
    _queue = [];
    _started = false;
    _safeNotify();
    if (hadProgress && !alreadyReported) {
      _tracker.bump();
      _reminders.reschedule();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _tracker.removeListener(refresh);
    super.dispose();
  }
}
