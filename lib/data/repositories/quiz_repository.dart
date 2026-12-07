import '../models/quiz_models.dart';
import '../models/word.dart';

abstract class QuizRepository {
  /// Danh sách từ để ra đề (một bộ hoặc tất cả).
  Future<List<Word>> getWordsForQuiz({int? deckId});

  Future<void> saveResult(QuizResult result);

  Future<List<QuizResult>> getHistory({int limit = 20});

  Future<void> clearHistory();
}
