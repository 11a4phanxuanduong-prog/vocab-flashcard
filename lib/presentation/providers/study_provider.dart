import 'package:flutter/foundation.dart';

import '../../data/models/word.dart';
import '../../data/repositories/study_repository.dart';
import 'progress_tracker.dart';

/// Tóm tắt hôm nay (số từ cần ôn / từ mới) và danh sách thẻ của phiên "Học hôm nay".
class StudyProvider extends ChangeNotifier {
  StudyProvider({
    required StudyRepository repository,
    required ProgressTracker tracker,
    required int Function() dailyGoal,
    DateTime Function()? clock,
  })  : _repository = repository,
        _tracker = tracker,
        _dailyGoal = dailyGoal,
        _clock = clock ?? DateTime.now {
    _tracker.addListener(refresh);
  }

  final StudyRepository _repository;
  final ProgressTracker _tracker;
  final int Function() _dailyGoal;
  final DateTime Function() _clock;

  bool _disposed = false;

  /// Số thẻ ôn tối đa trong một phiên, phần còn lại để phiên sau.
  static const int maxDuePerSession = 30;

  bool _preparing = false;

  /// Đang nạp bộ từ có sẵn cho tài khoản mới, chưa có gì để học.
  bool get isPreparing => _preparing;

  void setPreparing(bool value) {
    if (_preparing == value) return;
    _preparing = value;
    _safeNotify();
  }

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

  /// Số từ mới còn học trong hôm nay: đủ mục tiêu ngày rồi thì là 0.
  int get newCount {
    final room = _newRoom(_todayCount);
    return _newCount < room ? _newCount : room;
  }

  int _newRoom(int studiedToday) {
    final room = _dailyGoal() - studiedToday;
    return room < 0 ? 0 : room;
  }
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

  /// Các thẻ của phiên "Học hôm nay": từ đến hạn trước, rồi từ mới cho đủ mục tiêu ngày.
  /// Từ mới lấy từ chủ đề đang học dở trước khi sang chủ đề khác.
  Future<List<Word>> todayWords() async {
    final due = await _repository.getDueWords(before: _endOfToday);
    final studied = await _repository.countStudiedOn(_clock());
    final room = _newRoom(studied);
    final fresh = <Word>[];
    if (room > 0) {
      final lesson = await _repository.continueLearning();
      if (lesson != null) {
        fresh.addAll(await _repository.getNewWords(deckId: lesson.deckId, limit: room));
      }
      if (fresh.length < room) {
        final ids = {for (final w in fresh) w.id};
        final more = await _repository.getNewWords(limit: room);
        fresh.addAll(more.where((w) => !ids.contains(w.id)).take(room - fresh.length));
      }
    }
    return [...due.take(maxDuePerSession), ...fresh];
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
