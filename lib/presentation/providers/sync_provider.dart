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
  })  : _service = service,
        _auth = auth,
        _settings = settings,
        _decks = decks,
        _tracker = tracker;

  final CloudSyncService _service;
  final AuthProvider _auth;
  final SettingsProvider _settings;
  final DeckProvider _decks;
  final ProgressTracker _tracker;

  bool _busy = false;
  bool _disposed = false;

  bool get busy => _busy;
  bool get isAvailable => _service.isAvailable;

  /// Trả về thông báo (thành công hoặc lỗi) để hiện cho người dùng.
  Future<String> backup() async {
    final uid = _auth.user?.uid;
    if (uid == null) return 'Bạn cần đăng nhập để sao lưu.';
    return _run(() async {
      final n = await _service.backup(uid);
      await _settings.setLastBackup(DateTime.now());
      return 'Đã sao lưu $n bộ từ lên đám mây.';
    });
  }

  Future<String> restore() async {
    final uid = _auth.user?.uid;
    if (uid == null) return 'Bạn cần đăng nhập để khôi phục.';
    return _run(() async {
      final n = await _service.restore(uid);
      await _decks.load();
      _tracker.bump();
      return 'Đã khôi phục $n bộ từ từ đám mây.';
    });
  }

  Future<String> _run(Future<String> Function() action) async {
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
