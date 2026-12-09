import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/utils/sm2.dart';
import '../../data/models/word.dart';
import '../../data/repositories/study_repository.dart';
import '../../data/repositories/word_repository.dart';
import '../../data/services/reminder_service.dart';
import 'progress_tracker.dart';

/// Một lượt xem flashcard của một bài (hoặc danh sách từ cần ôn).
///
/// Người học lật từng thẻ, đi tới/lui tự do, và có thể chấm mức nhớ (Quên/Khó/Tốt/Dễ).
/// Chỉ thẻ đã chấm mới cập nhật lịch ôn SM-2, thống kê và chuỗi ngày học.
class FlashcardSession extends ChangeNotifier {
  FlashcardSession({
    required List<Word> words,
    required StudyRepository study,
    required WordRepository wordRepository,
    required ProgressTracker tracker,
    required ReminderService reminders,
    DateTime Function()? clock,
    Random? random,
  })  : _words = [...words],
        _study = study,
        _wordRepository = wordRepository,
        _tracker = tracker,
        _reminders = reminders,
        _clock = clock ?? DateTime.now,
        _random = random ?? Random();

  final StudyRepository _study;
  final WordRepository _wordRepository;
  final ProgressTracker _tracker;
  final ReminderService _reminders;
  final DateTime Function() _clock;
  final Random _random;

  List<Word> _words;
  int _index = 0;
  bool _flipped = false;
  bool _reported = false;
  bool _disposed = false;
  String? error;
  final Set<int> _opened = {};
  final Map<int, int> _ratings = {};

  List<Word> get words => List.unmodifiable(_words);
  int get total => _words.length;
  int get index => _index;
  bool get isEmpty => _words.isEmpty;
  Word? get current => _words.isEmpty ? null : _words[_index];
  bool get flipped => _flipped;
  bool get isFirst => _index == 0;
  bool get isLast => _index >= _words.length - 1;

  /// Số thẻ đã lật ít nhất một lần.
  int get openedCount => _opened.length;

  /// Số thẻ đã chấm mức nhớ.
  int get ratedCount => _ratings.length;
  int? get currentRating => _ratings[_index];

  /// Số thẻ theo từng mức, thứ tự [Quên, Khó, Tốt, Dễ].
  List<int> get ratingCounts {
    final counts = [0, 0, 0, 0];
    for (final r in _ratings.values) {
      counts[r]++;
    }
    return counts;
  }

  /// Số ngày ôn lại nếu chọn [rating] cho thẻ hiện tại (gợi ý trên nút).
  int previewDays(int rating) {
    final w = current;
    if (w == null) return 0;
    return Sm2.review(w, rating, _clock()).intervalDays;
  }

  void flip() {
    if (current == null) return;
    _flipped = !_flipped;
    if (_flipped) _opened.add(_index);
    _safeNotify();
  }

  void next() {
    if (isLast) return;
    _index++;
    _flipped = false;
    _safeNotify();
  }

  void previous() {
    if (isFirst) return;
    _index--;
    _flipped = false;
    _safeNotify();
  }

  /// Chấm mức nhớ cho thẻ hiện tại và lưu lịch ôn SM-2. Mỗi thẻ chỉ chấm một lần trong lượt này.
  /// Trả về false nếu không lưu được hoặc thẻ đã chấm rồi.
  Future<bool> rate(int rating) async {
    final word = current;
    if (word == null || _ratings.containsKey(_index)) return false;
    final now = _clock();
    final updated = Sm2.apply(word, rating, now);
    try {
      await _study.applyReview(updated, rating: rating, source: 'flashcard', at: now);
    } catch (_) {
      error = 'Không lưu được kết quả. Vui lòng thử lại.';
      _safeNotify();
      return false;
    }
    error = null;
    _words[_index] = updated;
    _ratings[_index] = rating;
    _reported = false;
    _safeNotify();
    return true;
  }

  Future<void> toggleFavorite() async {
    final w = current;
    if (w == null || w.id == null) return;
    final value = !w.isFavorite;
    try {
      await _wordRepository.setFavorite(w.id!, value);
    } catch (_) {
      return;
    }
    _words[_index] = w.copyWith(isFavorite: value);
    _safeNotify();
  }

  void shuffle() {
    _words.shuffle(_random);
    _restart();
  }

  void restart() => _restart();

  void _restart() {
    _index = 0;
    _flipped = false;
    _safeNotify();
  }

  /// Báo cho thống kê/nhắc học biết đã học xong (gọi khi hoàn thành hoặc rời màn hình).
  /// Chỉ làm việc nếu có thẻ mới được chấm kể từ lần báo trước.
  Future<void> finish() async {
    if (_ratings.isEmpty || _reported) return;
    _reported = true;
    _tracker.bump();
    try {
      await _reminders.reschedule();
    } catch (_) {}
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
