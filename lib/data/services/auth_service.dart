import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

class AppUser {
  const AppUser({required this.uid, this.email, this.displayName});

  final String uid;
  final String? email;
  final String? displayName;
}

/// Lỗi xác thực đã được chuyển sang thông báo tiếng Việt, hiển thị trực tiếp được.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  /// false khi chưa cấu hình Firebase (chưa đăng nhập được).
  bool get isAvailable;

  AppUser? get currentUser;

  Stream<AppUser?> get userChanges;

  /// Đăng nhập bằng tài khoản Google (qua Firebase Auth).
  Future<AppUser> signInWithGoogle();

  /// Đăng nhập bằng email và mật khẩu.
  Future<AppUser> signInWithEmail(String email, String password);

  /// Tạo tài khoản mới bằng email và mật khẩu, đặt luôn tên hiển thị.
  Future<AppUser> signUpWithEmail(String email, String password, String name);

  /// Gửi email đặt lại mật khẩu. Không cho biết email có tồn tại hay không.
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  Future<void> updateDisplayName(String name);
}

/// Dùng khi chưa cấu hình Firebase.
class NoopAuthService implements AuthService {
  @override
  bool get isAvailable => false;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> get userChanges => const Stream.empty();

  @override
  Future<AppUser> signInWithGoogle() async => throw const AuthException(
        'Chưa cấu hình Firebase nên chưa thể đăng nhập Google. '
        'Xem README.md, mục "Cấu hình Firebase và đăng nhập Google".',
      );

  @override
  Future<AppUser> signInWithEmail(String email, String password) async =>
      throw const AuthException(
        'Chưa cấu hình Firebase nên chưa thể đăng nhập. Xem README.md, mục "Cấu hình Firebase".',
      );

  @override
  Future<AppUser> signUpWithEmail(String email, String password, String name) async =>
      throw const AuthException(
        'Chưa cấu hình Firebase nên chưa thể tạo tài khoản. Xem README.md, mục "Cấu hình Firebase".',
      );

  @override
  Future<void> sendPasswordReset(String email) async => throw const AuthException(
        'Chưa cấu hình Firebase nên chưa thể gửi email đặt lại mật khẩu. '
        'Xem README.md, mục "Cấu hình Firebase".',
      );

  @override
  Future<void> signOut() async {}

  @override
  Future<void> updateDisplayName(String name) async {}
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google = GoogleSignIn(scopes: const ['email']);

  @override
  bool get isAvailable => true;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(uid: u.uid, email: u.email, displayName: u.displayName);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> get userChanges => _auth.userChanges().map(_map);

  /// Đăng nhập Google bằng hộp chọn tài khoản của hệ điều hành (Google Play Services),
  /// rồi đổi thành tài khoản Firebase. Không mở trình duyệt nên ổn định hơn trên máy ảo.
  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final account = await _google.signIn();
      if (account == null) {
        throw const AuthException('Bạn đã hủy đăng nhập Google.');
      }
      final tokens = await account.authentication;
      if (tokens.idToken == null) {
        throw const AuthException(
          'Google không trả về mã đăng nhập. Kiểm tra SHA-1 trong Firebase và file google-services.json.',
        );
      }
      final cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(
          idToken: tokens.idToken,
          accessToken: tokens.accessToken,
        ),
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Không đăng nhập được bằng Google.');
      }
      return _map(user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    } on PlatformException catch (e) {
      throw AuthException(_googleMessage(e));
    }
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) throw const AuthException('Không đăng nhập được. Vui lòng thử lại.');
      return _map(user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<AppUser> signUpWithEmail(String email, String password, String name) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) throw const AuthException('Không tạo được tài khoản. Vui lòng thử lại.');
      if (name.trim().isNotEmpty) {
        await user.updateDisplayName(name.trim());
        await user.reload();
      }
      return _map(_auth.currentUser ?? user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Không để lộ email nào đã đăng ký: coi như đã gửi.
      if (e.code == 'user-not-found') return;
      throw AuthException(_message(e.code));
    }
  }

  static String _googleMessage(PlatformException e) {
    final code = e.code.toLowerCase();
    final text = '${e.message}'.toLowerCase();
    if (code.contains('canceled') || code.contains('cancelled')) {
      return 'Bạn đã hủy đăng nhập Google.';
    }
    if (code == 'network_error' || text.contains('network')) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra lại.';
    }
    if (text.contains('10:') || text.contains('apiexception: 10')) {
      return 'Đăng nhập Google bị từ chối (mã 10): thiếu hoặc sai SHA-1/SHA-256 trong Firebase. '
          'Xem README, mục "Cấu hình Firebase và đăng nhập Google".';
    }
    return 'Không đăng nhập được bằng Google (${e.code}). Vui lòng thử lại.';
  }

  @override
  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<void> updateDisplayName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  static String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Email không hợp lệ.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không đúng.';
      case 'user-disabled':
        return 'Tài khoản đã bị vô hiệu hóa.';
      case 'email-already-in-use':
        return 'Email này đã được đăng ký.';
      case 'weak-password':
        return 'Mật khẩu quá yếu (tối thiểu 6 ký tự).';
      case 'network-request-failed':
        return 'Không có kết nối mạng. Vui lòng kiểm tra lại.';
      case 'too-many-requests':
        return 'Thử quá nhiều lần. Vui lòng đợi một lúc rồi thử lại.';
      case 'operation-not-allowed':
        return 'Chưa bật phương thức đăng nhập này trong Firebase Console.';
      case 'canceled':
      case 'web-context-canceled':
      case 'popup-closed-by-user':
        return 'Bạn đã hủy đăng nhập Google.';
      case 'account-exists-with-different-credential':
        return 'Email này đã đăng ký bằng phương thức khác. Hãy đăng nhập bằng email và mật khẩu.';
      default:
        return 'Có lỗi xảy ra ($code). Vui lòng thử lại.';
    }
  }
}
