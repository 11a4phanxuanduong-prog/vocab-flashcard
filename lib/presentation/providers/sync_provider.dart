import 'package:flutter/foundation.dart';

import '../../data/services/cloud_sync_service.dart';
import 'auth_provider.dart';
import 'deck_provider.dart';
import 'progress_tracker.dart';
import 'settings_provider.dart';

/// Sao lưu / khôi phục dữ liệu lên Firestore.
class SyncProvider extends ChangeNotifier {
  SyncProvider({
    required CloudSyncService service,
    required AuthProvider auth,
    required SettingsProvider settings,
    required DeckProvider decks,
    required ProgressTracker tracker,
    Future<void> Function()? afterRestore,
  })  : _service = service,
        _auth = auth,
        _settings = settings,
        _decks = decks,
        _tracker = tracker,
        _afterRestore = afterRestore;

  final CloudSyncService _service;
  final AuthProvider _auth;
  final SettingsProvider _settings;
  final DeckProvider _decks;
  final ProgressTracker _tracker;

  /// Sửa lại dữ liệu nạp sẵn sau khi khôi phục từ bản sao lưu cũ.
  final Future<void> Function()? _afterRestore;

  bool _busy = false;
  bool _disposed = false;

  bool get busy => _busy;
  bool get isAvailable => _service.isAvailable;

  /// Trả về thông báo (thành công hoặc lỗi) để hiện cho người dùng.
  ///
  /// Nếu trên đám mây có bản sao lưu mà máy này chưa từng có (vừa cài lại app, hoặc
  /// sao lưu từ máy khác) thì gọi [confirmOverwrite]; trả về false là dừng, không ghi đè.
  /// Kết quả null nghĩa là người dùng đã chọn không ghi đè.
  Future<String?> backup({
    required Future<bool> Function(CloudBackupInfo existing) confirmOverwrite,
  }) async {
    final uid = _auth.user?.uid;
    if (uid == null) return 'Bạn cần đăng nhập để sao lưu.';
    return _run(() async {
      final existing = await _service.currentBackup(uid);
      if (existing != null &&
          (existing.id == null || existing.id != await _settings.backupId()) &&
          !await confirmOverwrite(existing)) {
        return null;
      }
      final backupId = '${DateTime.now().microsecondsSinceEpoch}';
      final n = await _service.backup(uid, backupId: backupId);
      await _settings.setBackupId(backupId);
      await _settings.setLastBackup(DateTime.now());
      return 'Đã sao lưu $n bộ từ lên đám mây.';
    });
  }

  Future<String?> restore() async {
    final uid = _auth.user?.uid;
    if (uid == null) return 'Bạn cần đăng nhập để khôi phục.';
    return _run(() async {
      final source = await _service.currentBackup(uid);
      final n = await _service.restore(uid);
      if (source?.id != null) await _settings.setBackupId(source!.id!);
      try {
        await _afterRestore?.call();
      } catch (_) {
        // Khôi phục đã xong; chưa sửa được dữ liệu nạp sẵn thì vẫn học được.
      }
      await _decks.load();
      _tracker.bump();
      return 'Đã khôi phục $n bộ từ từ đám mây.';
    });
  }

  Future<String?> _run(Future<String?> Function() action) async {
    if (_busy) return 'Đang xử lý, vui lòng đợi.';
    _busy = true;
    _safeNotify();
    try {
      return await action();
    } on SyncException catch (e) {
      return e.message;
    } catch (_) {
      return 'Có lỗi xảy ra. Vui lòng thử lại.';
    } finally {
      _busy = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
