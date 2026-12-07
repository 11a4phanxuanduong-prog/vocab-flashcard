import '../models/word.dart';

/// Truy cập dữ liệu cho việc học flashcard và thống kê.
abstract class StudyRepository {
  /// Các từ đến hạn ôn (next_review <= [before]), cũ nhất trước.
  Future<List<Word>> getDueWords({int? deckId, required DateTime before});

  /// Các từ chưa học lần nào.
  Future<List<Word>> getNewWords({int? deckId, required int limit});

  Future<int> countDue({int? deckId, required DateTime before});

  Future<int> countNew({int? deckId});

  /// Lưu trạng thái SM-2 mới của từ và ghi một dòng lịch sử học.
  /// [source] là 'flashcard' hoặc 'quiz'.
  Future<void> applyReview(
    Word updated, {
    required int rating,
    required String source,
    required DateTime at,
  });

  /// Số từ khác nhau đã học trong ngày [day].
  Future<int> countStudiedOn(DateTime day);

  /// Số từ khác nhau đã học mỗi ngày kể từ [since] (khóa là ngày, không có giờ).
  Future<Map<DateTime, int>> dailyWordCounts({required DateTime since});

  /// [chưa học, đang học, đã thuộc].
  Future<List<int>> masteryCounts();
}
