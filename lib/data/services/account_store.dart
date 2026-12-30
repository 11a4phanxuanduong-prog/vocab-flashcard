import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../repositories/settings_repository.dart';
import 'oxford_importer.dart';

/// Mở đúng kho dữ liệu của tài khoản đang đăng nhập.
///
/// Mỗi tài khoản có tệp SQLite và hồ sơ riêng trên máy, nên người đăng nhập sau
/// không thấy (và không sao lưu nhầm) tiến độ của người trước.
class AccountStore {
  AccountStore({
    required DatabaseHelper database,
    required SettingsRepository settings,
    required OxfordImporter importer,
  })  : _database = database,
        _settings = settings,
        _importer = importer;

  final DatabaseHelper _database;
  final SettingsRepository _settings;
  final OxfordImporter _importer;

  Future<void> _tail = Future.value();

  /// Chuyển sang tài khoản [uid] (null: đã đăng xuất). Hoàn thành khi kho dữ liệu đã mở;
  /// việc nạp Oxford 3000 cho tài khoản mới chạy tiếp ở nền rồi gọi [onImported].
  ///
  /// Các lần chuyển xếp hàng, nên dữ liệu đang nạp không bao giờ rơi vào tài khoản khác.
  Future<void> open(String? uid, {void Function()? onImported}) {
    final opened = _tail.then((_) => _open(uid));
    _tail = opened.then((_) async {
      if (uid == null) return;
      try {
        await _importer.prepare(uid);
      } finally {
        onImported?.call();
      }
    }).catchError((Object _) {
      // Lỗi nạp dữ liệu không được làm app dừng; lần mở sau sẽ thử lại.
    });
    return opened;
  }

  Future<void> _open(String? uid) async {
    _settings.account = uid;
    final adopted = await _database.useAccount(uid);
    if (adopted && uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await _settings.adoptSharedProfile(prefs, uid);
      await OxfordImporter.adoptSharedFlags(prefs, uid);
    }
  }
}
