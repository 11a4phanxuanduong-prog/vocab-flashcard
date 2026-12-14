import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _user = _service.currentUser;
    _sub = _service.userChanges.listen((u) {
      _user = u;
      _safeNotify();
    });
  }

  final AuthService _service;
  StreamSubscription<AppUser?>? _sub;
  AppUser? _user;
  bool _busy = false;
  bool _disposed = false;

  /// false: chưa cấu hình Firebase nên không đăng nhập được.
  bool get isAvailable => _service.isAvailable;
  AppUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get busy => _busy;

  /// Bắt buộc đăng nhập Google mới được dùng ứng dụng.
  bool get requiresLogin => !isSignedIn;

  /// Các hàm dưới đây trả về null nếu thành công, hoặc thông báo lỗi tiếng Việt.
  Future<String?> signInWithGoogle() => _run(() => _service.signInWithGoogle());

  Future<String?> signInWithEmail(String email, String password) =>
      _run(() => _service.signInWithEmail(email, password));

  Future<String?> signUpWithEmail(String email, String password, String name) =>
      _run(() => _service.signUpWithEmail(email, password, name));

  Future<void> signOut() => _service.signOut();

  Future<String?> updateDisplayName(String name) =>
      _run(() => _service.updateDisplayName(name));

  Future<String?> _run(Future<void> Function() action) async {
    _busy = true;
    _safeNotify();
    try {
      await action();
      return null;
    } on AuthException catch (e) {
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
    _sub?.cancel();
    super.dispose();
  }
}
