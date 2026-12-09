import '../models/quiz_models.dart';
import '../models/word.dart';

abstract class QuizRepository {
  /// Danh sách từ để ra đề: một bộ ([deckId]), một nhóm ([groupName], tùy chọn kèm [topic]) hoặc tất cả.
  Future<List<Word>> getWordsForQuiz({int? deckId, String? groupName, String? topic});

  Future<void> saveResult(QuizResult result);

  Future<List<QuizResult>> getHistory({int limit = 20});

  Future<void> clearHistory();
}
