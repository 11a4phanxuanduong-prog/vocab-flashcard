import '../models/deck_backup.dart';

/// Nạp thêm bộ từ vào máy mà không xóa dữ liệu hiện có.
abstract class ImportRepository {
  /// Thêm các bộ từ trong [decks]. Bộ nào đã có cùng tên và cùng nhóm sẽ được bỏ qua.
  /// Trả về số từ đã thêm.
  Future<int> addDecks(List<DeckBackup> decks);

  /// Xóa các bộ có tên bắt đầu bằng [namePrefix], chưa nhóm và chưa được học
  /// (không có từ nào đã ôn hoặc đánh dấu yêu thích). Trả về số bộ đã xóa.
  Future<int> removeUnstudiedDecks(String namePrefix);
}
