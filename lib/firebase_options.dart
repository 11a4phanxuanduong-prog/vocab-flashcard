// FILE MẪU: chưa có cấu hình Firebase.
//
// Để đăng nhập Google được, chạy `flutterfire configure` trong thư mục dự án.
// Lệnh này ghi đè file này bằng cấu hình thật của project Firebase của bạn
// (xem README.md, mục "Cấu hình Firebase và đăng nhập Google").
//
// Chừng nào chưa cấu hình, ứng dụng vẫn mở được nhưng màn hình đăng nhập sẽ báo
// "chưa được cấu hình Firebase" và không vào được ứng dụng.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'Chưa cấu hình Firebase. Chạy: flutterfire configure',
      );
}
