import 'package:flutter/foundation.dart';

/// Phát tín hiệu "dữ liệu học đã thay đổi" (học xong, làm quiz, thêm/xóa từ)
/// để các màn hình tóm tắt/thống kê tự tải lại.
class ProgressTracker extends ChangeNotifier {
  int _revision = 0;

  int get revision => _revision;

  void bump() {
    _revision++;
    notifyListeners();
  }
}
