import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  /// [onAccountChanged] mở kho dữ liệu của tài khoản vừa đăng nhập (null: đã đăng xuất).
  AuthProvider(this._service, {this.onAccountChanged}) {
    _user = _service.currentUser;
    _openAccount().ignore();
    _sub = _service.userChanges.listen((u) {
      _user = u;
      _openAccount().ignore();
      _safeNotify();
    });
  }

  final AuthService _service;
  final Future<void> Function(String? uid)? onAccountChanged;

  (String?,)? _openedFor;
  Future<void> _opened = Future.value();

  /// Mở kho của tài khoản hiện tại; gọi lại với cùng tài khoản thì chờ lần mở trước.
  Future<void> _openAccount() {
    final uid = _user?.uid;
    if (_openedFor == (uid,)) return _opened;
    _openedFor = (uid,);
    return _opened = () async {
      try {
        await onAccountChanged?.call(uid);
      } catch (_) {
        _openedFor = null; // lần sau thử mở lại
        rethrow;
      }
    }();
  }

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
  Future<String?> signInWithGoogle() => _signIn(() => _service.signInWithGoogle());

  Future<String?> signInWithEmail(String email, String password) =>
      _signIn(() => _service.signInWithEmail(email, password));

  Future<String?> signUpWithEmail(String email, String password, String name) =>
      _signIn(() => _service.signUpWithEmail(email, password, name));

  Future<String?> sendPasswordReset(String email) =>
      _run(() => _service.sendPasswordReset(email));

  Future<void> signOut() => _service.signOut();

  Future<String?> updateDisplayName(String name) =>
      _run(() => _service.updateDisplayName(name));

  /// Chỉ báo đăng nhập xong khi kho của tài khoản đó đã mở, để màn hình chính
  /// không kịp hiện dữ liệu của người khác.
  Future<String?> _signIn(Future<AppUser> Function() action) => _run(() async {
        _user = await action();
        await _openAccount();
      });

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
