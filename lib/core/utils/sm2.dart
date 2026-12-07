import '../../data/models/word.dart';

/// Mức tự đánh giá khi học flashcard.
class ReviewRating {
  ReviewRating._();

  static const int forgot = 0;
  static const int hard = 1;
  static const int good = 2;
  static const int easy = 3;

  static const List<int> all = [forgot, hard, good, easy];

  static String label(int rating) {
    switch (rating) {
      case hard:
        return 'Khó';
      case good:
        return 'Tốt';
      case easy:
        return 'Dễ';
      case forgot:
      default:
        return 'Quên';
    }
  }
}

class Sm2Result {
  const Sm2Result({
    required this.repetitions,
    required this.easeFactor,
    required this.intervalDays,
    required this.nextReview,
    required this.mastery,
  });

  final int repetitions;
  final double easeFactor;
  final int intervalDays;
  final DateTime nextReview;
  final int mastery;
}

/// Thuật toán lặp lại ngắt quãng SM-2 (SuperMemo-2).
///
/// - Quên -> chất lượng q=1, Khó -> 3, Tốt -> 4, Dễ -> 5.
/// - q < 3: học lại từ đầu (repetitions = 0), ôn lại sau 1 ngày, EF giữ nguyên.
/// - q >= 3: lần 1 -> 1 ngày, lần 2 -> 6 ngày, các lần sau -> interval * EF.
/// - EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02)), tối thiểu 1.3.
/// - Từ có khoảng ôn >= 21 ngày được xem là "Đã thuộc".
class Sm2 {
  Sm2._();

  static const List<int> _quality = [1, 3, 4, 5];
  static const double minEase = 1.3;
  static const int masteredIntervalDays = 21;

  static Sm2Result review(Word word, int rating, DateTime now) {
    final q = _quality[rating];

    var ease = word.easeFactor;
    int repetitions;
    int interval;

    if (q < 3) {
      repetitions = 0;
      interval = 1;
    } else {
      ease = ease + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
      if (ease < minEase) ease = minEase;

      repetitions = word.repetitions + 1;
      if (repetitions == 1) {
        interval = 1;
      } else if (repetitions == 2) {
        interval = 6;
      } else {
        interval = (word.intervalDays * ease).round();
      }
      if (interval < 1) interval = 1;
    }

    return Sm2Result(
      repetitions: repetitions,
      easeFactor: ease,
      intervalDays: interval,
      nextReview: DateTime(now.year, now.month, now.day + interval),
      mastery: interval >= masteredIntervalDays
          ? MasteryLevel.mastered
          : MasteryLevel.learning,
    );
  }

  /// Trả về bản sao của [word] với trạng thái SM-2 mới sau khi đánh giá.
  static Word apply(Word word, int rating, DateTime now) {
    final r = review(word, rating, now);
    return word.copyWith(
      repetitions: r.repetitions,
      easeFactor: r.easeFactor,
      intervalDays: r.intervalDays,
      nextReview: r.nextReview,
      mastery: r.mastery,
    );
  }
}
