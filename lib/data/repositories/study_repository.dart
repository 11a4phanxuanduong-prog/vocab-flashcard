import '../models/word.dart';

/// Chủ đề đang học dở, dùng cho thẻ "Tiếp tục học" ở màn Trang chủ.
class ContinueLesson {
  const ContinueLesson({
    required this.deckId,
    required this.groupName,
    required this.topic,
    required this.studied,
    required this.total,
  });

  /// Bài (bộ từ) nên mở tiếp: bài đầu tiên của chủ đề còn từ chưa học.
  final int deckId;
  final String groupName;
  final String topic;
  final int studied;
  final int total;

  double get progress => total == 0 ? 0 : studied / total;
}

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

  /// Chủ đề nên học tiếp (ưu tiên chủ đề đã học dở), null nếu không còn từ mới.
  Future<ContinueLesson?> continueLearning();

  /// Các từ đã học (đã có lịch ôn), đến hạn trước, tối đa [limit] từ.
  Future<List<Word>> getReviewWords({int limit = 300});

  /// Đánh dấu một từ là đã thuộc: dời lịch ôn sang 30 ngày sau.
  Future<void> markMemorized(int wordId, DateTime now);
}
