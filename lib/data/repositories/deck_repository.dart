import '../models/deck.dart';

/// Hợp đồng truy cập dữ liệu bộ từ. UI/Provider chỉ biết lớp trừu tượng này.
abstract class DeckRepository {
  /// Lấy toàn bộ bộ từ kèm số từ ([Deck.wordCount]), mới tạo nhất trước.
  Future<List<Deck>> getAll();

  /// Thêm bộ từ, trả về id mới.
  Future<int> insert(Deck deck);

  Future<void> update(Deck deck);

  /// Xóa bộ từ (các từ thuộc bộ bị xóa theo).
  Future<void> delete(int id);
}
