# Từ Vựng Flashcard

Ứng dụng di động học từ vựng tiếng Anh bằng **flashcard** và thuật toán **lặp lại ngắt quãng SM-2**, viết bằng Flutter. Đồ án môn CMP177 – Lập trình trên thiết bị di động.

Ứng dụng có sẵn khoảng **3.470 từ** (Oxford 3000 chia theo cấp CEFR A1–B2 và các chủ đề nhỏ như Gia đình, Thức ăn, Du lịch), học được cả khi không có mạng, và **bắt buộc đăng nhập bằng tài khoản Google**.

## Ảnh chụp màn hình

Ảnh chụp trên máy ảo Android (Pixel 9).

| Đăng nhập Google | Bộ từ theo nhóm cấp độ | Nhóm mở rộng thành các chủ đề |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-dang-nhap.png" width="240" alt="Màn hình đăng nhập Google"> | <img src="docs/screenshots/02-bo-tu-nhom.png" width="240" alt="Danh sách bộ từ chia nhóm Từ vựng A1, A2, B1, B2"> | <img src="docs/screenshots/03-nhom-mo-rong.png" width="240" alt="Nhóm Từ vựng A1 mở ra các chủ đề nhỏ"> |
| **Chi tiết một bộ từ** | **Thống kê học tập** | **Cài đặt** |
| <img src="docs/screenshots/04-chi-tiet-bo-tu.png" width="240" alt="Danh sách từ trong bộ Từ vựng A1 › Thức ăn"> | <img src="docs/screenshots/05-thong-ke.png" width="240" alt="Biểu đồ thống kê và mục tiêu hôm nay"> | <img src="docs/screenshots/06-cai-dat.png" width="240" alt="Màn hình cài đặt: giao diện, nhắc học, dữ liệu"> |

## Chức năng

**Tài khoản**
- Đăng nhập bằng **tài khoản Google** (Firebase Authentication); chưa đăng nhập thì không vào được ứng dụng. Không có mã PIN, không có đăng nhập bằng email/mật khẩu.
- Đăng xuất trong Cài đặt. Dữ liệu học trên máy vẫn được giữ.

**Bộ từ vựng**
- Quản lý bộ từ và từ vựng: thêm, sửa, xóa; ảnh minh họa; phiên âm, loại từ, nghĩa, ví dụ.
- Bộ từ **chia nhóm lớn theo cấp độ**, bên trong là các chủ đề nhỏ. Ví dụ: `Từ vựng A1` › `Gia đình`, `Thức ăn`, `Du lịch`...
- Sẵn **Oxford 3000** (4 bộ theo cấp A1–B2) và 8 chủ đề nhỏ (480 từ) có cấp độ theo Oxford 3000.
- Tìm kiếm theo tên bộ và theo từ vựng; lọc theo mức độ thuộc, từ yêu thích; nghe phát âm (Text-to-Speech).

**Học flashcard**
- Thẻ lật 3D; đánh giá **Quên / Khó / Tốt / Dễ**; SM-2 tính ngày ôn tiếp theo; danh sách từ cần ôn hôm nay.

**Quiz**
- Bốn dạng: chọn nghĩa, chọn từ, điền từ theo nghĩa, điền từ theo phát âm. Chấm điểm, lưu lịch sử và cập nhật mức độ nhớ.

**Thống kê**
- Biểu đồ cột/đường theo ngày, tuần, tháng; biểu đồ tròn (đã thuộc / đang học / chưa học); chuỗi ngày học và mục tiêu mỗi ngày.

**Khác**
- Thông báo nhắc học hằng ngày, nhắc khi có từ đến hạn ôn, nhắc giữ chuỗi ngày.
- Sao lưu và khôi phục dữ liệu lên Firestore.
- Lưu trữ cục bộ bằng SQLite, giao diện sáng/tối.

## Công nghệ

- Flutter / Dart, quản lý trạng thái bằng **Provider**
- **SQLite** (`sqflite`) cho dữ liệu cục bộ, `shared_preferences` cho cài đặt
- **Firebase**: Authentication (Google), Cloud Firestore (sao lưu)
- `flutter_tts` (phát âm), `flutter_local_notifications` (nhắc học), `image_picker` (ảnh minh họa)
- Đăng nhập Google gốc bằng `google_sign_in`, đổi sang tài khoản Firebase

## Cấu trúc thư mục

```
lib/
  core/            constants, theme, routes, utils (sm2, quiz_builder, stats_calculator)
  data/
    models/        Deck, Word, QuizResult, DeckBackup ...
    database/      DatabaseHelper (SQLite, migration v1 -> v3)
    repositories/  lớp trừu tượng + bản SQLite (UI không gọi CSDL trực tiếp)
    services/      auth (Google), đồng bộ Firestore, thông báo, TTS, ảnh, nạp dữ liệu
    seed/          dữ liệu mẫu
  presentation/
    providers/     Provider (ChangeNotifier): logic trạng thái
    screens/       decks, words, study, quiz, stats, settings, auth, splash
    widgets/       FlipCard, biểu đồ vẽ bằng CustomPainter...
  app.dart, app_providers.dart, main.dart
assets/data/       oxford3000.csv, topics.csv
test/              unit test và widget test (dùng repository giả, không cần máy ảo)
docs/screenshots/  ảnh chụp màn hình
```

Luồng dữ liệu: `Screen -> Provider -> Repository (interface) -> SQLite / Firestore`.

## Chạy ứng dụng

Yêu cầu: Flutter (đã thử với 3.50.1), Android SDK, một máy ảo hoặc điện thoại Android.

```
flutter pub get
flutter test
flutter run
```

> - Không chạy được trên Chrome/Windows vì dùng SQLite và thông báo.
> - Chạy từ thư mục có đường dẫn **không dấu và không có ký tự đặc biệt** (ví dụ `C:\dev\vocab_flashcard`). Đường dẫn có chữ như "Đ" làm Gradle báo lỗi `GradleWrapperMain`.

## Cấu hình Firebase và đăng nhập Google (bắt buộc)

Repo này **không chứa cấu hình Firebase của tác giả** (`google-services.json`, `firebase_options.dart` thật). File `lib/firebase_options.dart` trong repo chỉ là bản mẫu. Chưa cấu hình thì màn hình đăng nhập báo "chưa được cấu hình Firebase" và không vào được ứng dụng. Bạn cần Firebase project của riêng mình:

1. Vào https://console.firebase.google.com, tạo project.
2. **Authentication › Sign-in method**: bật **Google** (chọn email hỗ trợ, rồi Save).
3. Lấy dấu vân tay **SHA-1 và SHA-256** của khóa debug (Windows: `gradlew signingReport` trong thư mục `android`, hoặc dùng `keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android`) và thêm vào **Project settings › Your apps › Android app › Add fingerprint**.
4. **Firestore Database**: tạo database (cần nếu muốn dùng sao lưu), rồi đặt Rules:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid}/{document=**} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
     }
   }
   ```
5. Cài công cụ (cần Node.js) và đăng nhập:
   ```
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   ```
6. Trong thư mục dự án chạy `flutterfire configure`, chọn project vừa tạo và nền tảng **android**, **dùng đúng package `com.hutech.vocab_flashcard`** (hoặc đổi package trong `android/app/build.gradle.kts`). Lệnh này tạo `lib/firebase_options.dart` và `android/app/google-services.json`.
7. Nếu bạn bật Google sau khi đã tải `google-services.json`, chạy lại `flutterfire configure` để file có đủ khóa OAuth.
8. `flutter run`.

## Thuật toán SM-2

Chất lượng q: Quên = 1, Khó = 3, Tốt = 4, Dễ = 5.
- q < 3: học lại (repetitions = 0), ôn lại sau 1 ngày, EF giữ nguyên.
- q >= 3: lần 1 → 1 ngày; lần 2 → 6 ngày; lần sau → interval × EF.
- EF mới = EF + (0.1 − (5−q) × (0.08 + (5−q) × 0.02)), tối thiểu 1.3.
- Từ có khoảng ôn >= 21 ngày được tính là "Đã thuộc".

## Nguồn dữ liệu từ vựng

Ghi nguồn cũng hiển thị trong ứng dụng: Cài đặt › "Nguồn dữ liệu học tập".

- **Danh sách từ:** The Oxford 3000 (Oxford University Press), 2.994 từ chia thành 4 bộ theo cấp CEFR A1–B2.
- **Phiên âm (IPA):** Từ điển Anh–Việt thichhoc.com (thichhoc-dict) v0.9.0,
  https://github.com/thichhoc-org/thichhoc-dict, giấy phép **CC BY-SA 4.0**.
  Nguồn gốc của từ điển này: WordNet 3.1 (Princeton), CMUdict (CMU), Wiktionary. Dữ liệu đã được chỉnh sửa (chọn lọc, ghép theo từ).
  Do điều khoản share-alike, file `assets/data/oxford3000.csv` được phát hành theo CC BY-SA 4.0.
- **Nghĩa tiếng Việt và câu ví dụ:** do AI tạo, có đối chiếu với từ điển trên (khoảng 200 từ lệch nhau được lập danh sách để rà soát,
  xem `data/review_differences.csv`). Chưa được kiểm duyệt đầy đủ bởi con người.

### Từ vựng theo chủ đề (`assets/data/topics.csv`)

- 8 chủ đề nhỏ (Gia đình, Thức ăn, Du lịch, Công việc, Sức khỏe, Công nghệ, Trường học, Mua sắm), **480 từ**.
- **96 từ đầu** (phiên âm kiểu Anh, nghĩa, ví dụ) do AI soạn. **384 từ bổ sung** lấy dữ liệu từ `oxford3000.csv`; AI chỉ chọn từ và xếp vào chủ đề.
- **Cấp độ** của từng từ (cột `level`) lấy từ Oxford 3000. Từ không có trong danh sách nằm ở nhóm "Từ vựng mở rộng".
- Chưa được con người kiểm duyệt.

## Kiểm thử

```
flutter test
```

40 test: SM-2, dựng quiz, thống kê, sao lưu, nhập dữ liệu Oxford và chủ đề, gom bộ từ theo nhóm, luồng đăng nhập Google (bắt buộc, thất bại, đăng xuất) và các màn hình chính. Test dùng repository và dịch vụ đăng nhập giả nên không cần mạng hay Firebase.

## Hạn chế đã biết

- Mới thử trên **máy ảo Android**; chưa thử trên điện thoại thật, iOS hay web.
- Màn **Học** và **Quiz** liệt kê mọi bộ từ trong một danh sách chip (khoảng 50 bộ sau khi chia nhóm) nên khá dài; chưa gom theo nhóm như màn Bộ từ.
- Sao lưu/khôi phục Firestore chưa được thử đầy đủ với dữ liệu thật.
- Dữ liệu do AI soạn (nghĩa, ví dụ, chủ đề) cần người có chuyên môn rà soát trước khi dùng chính thức. Một số bộ chủ đề ở cấp cao có rất ít từ.
- Bộ từ chủ đề cũ ("Chủ đề: X") trên máy đã cài bản trước sẽ được thay bằng cấu trúc mới chỉ khi chưa học từ nào trong đó.

## Xử lý sự cố thường gặp

- **Gradle báo `PKIX path building failed` hoặc không tải được plugin:** phần mềm diệt virus đang quét HTTPS (ví dụ Avast Web Shield) làm Java không tin chứng chỉ. Tắt tạm tính năng quét HTTPS khi build, hoặc cho Java tin chứng chỉ gốc của phần mềm đó.
- **Đăng nhập Google báo lỗi `ApiException: 10` hoặc `sign_in_failed`:** thiếu hoặc sai SHA-1/SHA-256 trong Firebase, hoặc `google-services.json` cũ; làm lại bước 3 và 6–7 ở trên.
- **Lỗi build liên quan `desugar` / `flutter_local_notifications`:** đã bật `coreLibraryDesugaring` trong `android/app/build.gradle.kts`.
- **Máy ảo không phát âm:** cài/bật Google Text-to-Speech trong cài đặt máy ảo.
- **Màn hình Flutter đen trên máy ảo:** khởi động máy ảo với `-gpu host`.
- **Không nhận thông báo:** cấp quyền thông báo cho ứng dụng (Android 13+); thông báo dùng lịch gần đúng nên có thể lệch vài phút.
