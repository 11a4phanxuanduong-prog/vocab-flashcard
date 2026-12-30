import '../models/deck_backup.dart';

/// Nạp thêm bộ từ vào máy mà không xóa dữ liệu hiện có.
abstract class ImportRepository {
  /// Thêm các bộ từ trong [decks]. Bộ nào đã có cùng nhóm, chủ đề và tên sẽ được bỏ qua.
  /// Trả về số từ đã thêm.
  Future<int> addDecks(List<DeckBackup> decks);

  /// Chuyển các bộ nạp sẵn kiểu cũ (mỗi cấp một bộ lớn, hoặc bộ "Chủ đề: X") sang cấu trúc bài học mới.
  ///
  /// Với từ đã học hoặc đánh dấu yêu thích, tiến độ SM-2 và lịch sử học được chép sang từ tương ứng
  /// (cùng chữ, cùng loại từ, cùng cấp) trong các bài mới. Bộ cũ chỉ bị xóa khi mọi từ đã học
  /// trong đó đều chuyển được; bộ còn từ không tìm thấy bản mới được giữ lại. Bộ do người dùng
  /// tự tạo không bị đụng tới. Trả về số bộ cũ đã xóa.
  Future<int> migrateLegacyDecks();

  /// Sửa các từ nạp sẵn cho khớp [decks]: đổi phiên âm nếu còn đúng giá trị trong
  /// [oldPhonetics], chuyển từ sang bài mới nếu chủ đề hoặc số bài đã đổi.
  /// Tiến độ học đi theo từ. Trả về số từ đã sửa.
  Future<int> applyCorrections(
    List<DeckBackup> decks, {
    required Map<String, String> oldPhonetics,
  });
}
