# VocabUp – Từ Vựng Flashcard

Ứng dụng di động học từ vựng tiếng Anh bằng **flashcard** và thuật toán **lặp lại ngắt quãng SM-2**, viết bằng Flutter. Đồ án môn CMP177 – Lập trình trên thiết bị di động.

Ứng dụng có sẵn **3.009 từ**: toàn bộ Oxford 3000 chia theo cấp CEFR A1–B2, mỗi cấp chia tiếp thành các chủ đề (Con người & gia đình, Thức ăn, Du lịch...) rồi thành các **bài khoảng 10 từ**. Học được cả khi không có mạng và **bắt buộc đăng nhập** bằng tài khoản Google hoặc email.

## Ảnh chụp màn hình

Ảnh chụp trên máy ảo Android; thông tin tài khoản đã được che.

| **Trang chủ** | **Học: nhóm cấp độ** | **Nhóm mở ra các chủ đề** |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01-trang-chu.png" width="220" alt="Trang chủ: thẻ chuỗi ngày, mục tiêu và tiếp tục học"> | <img src="docs/screenshots/02-hoc.png" width="220" alt="Tab Học: Ôn tập, Quiz và các nhóm Từ vựng A1 đến B2"> | <img src="docs/screenshots/03-nhom-mo-rong.png" width="220" alt="Nhóm Từ vựng A1 mở ra các chủ đề"> |
| **Chủ đề chia thành các bài** | **Flashcard: mặt trước** | **Flashcard: mặt sau** |
| <img src="docs/screenshots/04-chu-de-va-bai.png" width="220" alt="Chủ đề Chuyển động và di chuyển có Bài 1, Bài 2"> | <img src="docs/screenshots/05-flashcard-mat-truoc.png" width="220" alt="Thẻ flashcard mặt trước với từ và phiên âm"> | <img src="docs/screenshots/06-flashcard-mat-sau.png" width="220" alt="Thẻ flashcard mặt sau với nghĩa và bốn nút Quên, Khó, Tốt, Dễ"> |
| **Quiz** | **Thống kê** | **Cài đặt** |
| <img src="docs/screenshots/07-quiz.png" width="220" alt="Màn Kiểm tra với 5 dạng câu hỏi"> | <img src="docs/screenshots/08-thong-ke.png" width="220" alt="Thống kê chuỗi ngày và số từ đã học"> | <img src="docs/screenshots/09-cai-dat.png" width="220" alt="Cài đặt ngôn ngữ, màu chủ đề và chế độ sáng tối"> |

## Chức năng

**Tài khoản**
- Đăng nhập bằng **tài khoản Google** (Firebase Authentication); chưa đăng nhập thì không vào được ứng dụng. Ngoài ra có đăng ký và đăng nhập bằng email/mật khẩu (cần bật **Email/Password** trong Firebase Console), có **quên mật khẩu** gửi liên kết đặt lại qua email. Không có mã PIN.
- Đăng xuất trong Cài đặt. Dữ liệu học trên máy vẫn được giữ và **tách riêng theo từng tài khoản**: người đăng nhập sau không thấy tiến độ của người trước.

**Giao diện VocabUp (theo thiết kế Figma)**
- 4 tab: Trang chủ, Học, Thống kê, Cài đặt; có onboarding, đăng nhập Google hoặc email.
- Song ngữ Việt/Anh và 4 bảng màu, chế độ sáng/tối, chọn trong Cài đặt.
- Quiz 5 dạng: chọn nghĩa, chọn từ, điền từ theo nghĩa, điền từ theo phát âm, ghép cặp.

**Học hôm nay**
- Nút **Học hôm nay** ở Trang chủ gộp từ đến hạn ôn (tối đa 30 từ mỗi phiên) và từ mới cho đủ mục tiêu ngày.
- Từ chấm **Quên** quay lại cuối phiên để học lại ngay, cho tới khi nhớ.
- Bộ lọc **Hay sai** trong mục Ôn tập liệt kê các từ chưa thuộc đã sai từ 2 lần, sai nhiều xếp trước. Luyện nhóm này không đẩy lịch ôn của từ chưa đến hạn.

**Bộ từ và flashcard (gộp làm một)**
- Bộ từ chia ba tầng: nhóm cấp độ (`Từ vựng A1`...) › chủ đề (`Con người & gia đình`...) › bài (`Bài 1`, khoảng 10 từ). Mọi từ Oxford 3000 đều nằm trong một bài.
- **Chạm một bài là vào ngay bộ flashcard**: thẻ lật có phiên âm, nút nghe phát âm, đánh dấu từ yêu thích; vuốt ngang để sang thẻ khác.
- Sau khi lật thẻ, chấm một trong bốn mức **Quên / Khó / Tốt / Dễ** (mỗi nút hiện số ngày đến lần ôn sau); thuật toán **SM-2** tính ngày ôn tiếp theo. Mục **Ôn tập** ở tab Học liệt kê từ đến hạn, cho đánh dấu "Đã thuộc" và bắt đầu phiên ôn.
- Tạo bộ riêng, thêm/sửa/xóa từ, ảnh minh họa; tìm kiếm theo tên bộ và từ vựng.

**Quiz**
- Năm dạng: chọn nghĩa, chọn từ, điền từ theo nghĩa, điền từ theo phát âm, ghép cặp. Chọn phạm vi ra đề: tất cả, một cấp độ (kèm chủ đề) hoặc một bộ của bạn. Dạng điền từ nhận mọi từ cùng nghĩa với đề; phương án nhiễu không trùng nghĩa với đáp án. Chấm điểm, lưu lịch sử và chỉ cập nhật lịch ôn SM-2 với từ đã đến hạn.

**Thống kê**
- Biểu đồ cột/đường theo ngày, tuần, tháng; biểu đồ tròn (đã thuộc / đang học / chưa học); chuỗi ngày học và mục tiêu mỗi ngày.

**Chuỗi ngày học**
- Thẻ chuỗi ngày (7 ngày trong tuần) ở Trang chủ; học xong một bài hiện hộp chúc mừng với chuỗi hiện tại.
- Thông báo: báo chuỗi sau bài học đầu tiên trong ngày (kèm mốc 3, 7, 14, 30 ngày...), nhắc lúc 21:00 khi chuỗi sắp mất và báo sáng hôm sau nếu bỏ lỡ. Bỏ lỡ một ngày là mất chuỗi.

**Khác**
- Thông báo nhắc học hằng ngày, nhắc khi có từ đến hạn ôn, thông báo chuỗi ngày học.
- Sao lưu và khôi phục bộ từ, lịch sử học và kết quả quiz lên Firestore; hỏi lại trước khi ghi đè bản sao lưu mà máy chưa có (ví dụ vừa cài lại ứng dụng).
- Lưu trữ cục bộ bằng SQLite, giao diện sáng/tối.

## Công nghệ

- Flutter / Dart, quản lý trạng thái bằng **Provider**
- **SQLite** (`sqflite`) cho dữ liệu cục bộ, `shared_preferences` cho cài đặt
- **Firebase**: Authentication (Google, email), Cloud Firestore (sao lưu)
- `flutter_tts` (phát âm), `flutter_local_notifications` (nhắc học), `image_picker` (ảnh minh họa)
- Đăng nhập Google gốc bằng `google_sign_in`, đổi sang tài khoản Firebase

## Cấu trúc thư mục

```
lib/
  core/            constants, theme, routes, utils (sm2, quiz_builder, stats_calculator)
  data/
    models/        Deck, Word, QuizResult, DeckBackup ...
    database/      DatabaseHelper (SQLite, migration v1 -> v4, mỗi tài khoản một tệp)
    repositories/  lớp trừu tượng + bản SQLite (UI không gọi CSDL trực tiếp)
    services/      auth (Google, email), kho theo tài khoản, đồng bộ Firestore, thông báo, TTS, ảnh, nạp dữ liệu
  presentation/
    providers/     Provider (ChangeNotifier): logic trạng thái
    screens/       decks, words, study, quiz, stats, settings, auth, splash
    widgets/       FlipCard, biểu đồ vẽ bằng CustomPainter...
  app.dart, app_providers.dart, main.dart
assets/data/       oxford3000.csv (từ, chủ đề, bài)
test/              unit test và widget test (repository giả và SQLite trên máy tính, không cần máy ảo)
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

Repo này **không chứa cấu hình Firebase của tác giả** (`google-services.json`, `firebase_options.dart` thật). File `lib/firebase_options.dart` trong repo chỉ là bản mẫu. Thiếu `google-services.json` thì `flutter run` sẽ dừng ở bước build, nên cần làm mục này trước khi chạy ứng dụng. Bạn cần Firebase project của riêng mình:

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

- **Danh sách từ:** The Oxford 3000 (Oxford University Press), 2.994 từ chia theo cấp CEFR A1–B2.
- **Phiên âm (IPA):** Từ điển Anh–Việt thichhoc.com (thichhoc-dict) v0.9.0,
  https://github.com/thichhoc-org/thichhoc-dict, giấy phép **CC BY-SA 4.0**.
  Nguồn gốc của từ điển này: WordNet 3.1 (Princeton), CMUdict (CMU), Wiktionary. Dữ liệu đã được chỉnh sửa (chọn lọc, ghép theo từ).
  Do điều khoản share-alike, file `assets/data/oxford3000.csv` được phát hành theo CC BY-SA 4.0.
- **Nghĩa tiếng Việt và câu ví dụ:** do AI tạo, có đối chiếu với từ điển trên (khoảng 200 từ lệch nhau được lập danh sách để rà soát,
  xem `data/review_differences.csv`). Chưa được kiểm duyệt đầy đủ bởi con người.

### Chủ đề và bài học

- Mọi từ có thêm hai cột trong `assets/data/oxford3000.csv`: `topic` (chủ đề) và `lesson` (số bài). Trong cùng cấp và chủ đề, từ xếp A-Z rồi chia đều thành các bài khoảng 10 từ.
- **Chủ đề** được suy ra tự động từ nhóm nghĩa (lexicographer file) của **nghĩa phổ biến nhất** của từ trong **WordNet 3.0** (© Princeton University; giấy phép đầy đủ trong `docs/WORDNET_LICENSE.txt`). Ví dụ nhóm "person" thành "Con người & gia đình", "food" thành "Thức ăn & đồ uống". Tính từ, trạng từ và từ chức năng xếp theo loại từ. Cách này **có thể xếp sai** với từ nhiều nghĩa; 46 từ xếp sai rõ ràng đã được chuyển chủ đề bằng tay (ví dụ `queen`, `land`, `first`).
- **8 chủ đề do tác giả chọn trước** (Con người & gia đình, Thức ăn & đồ uống, Du lịch & địa điểm, Công việc, Sức khỏe & cơ thể, Công nghệ, Trường học, Mua sắm & tiền bạc) giữ nguyên cho 466 từ đã được AI xếp vào đó; AI chỉ chọn từ, dữ liệu lấy từ Oxford 3000.
- **Phiên âm:** 40 từ đã được sửa so với nguồn, gồm từ đọc khác nhau theo loại từ (`wind`, `lead`, `read`...) và từ đặt sai dấu nhấn (`career`, `direct`...).
- 15 từ **ngoài Oxford 3000** (nhóm "Từ vựng mở rộng") do AI soạn, chưa được con người kiểm duyệt.
- Cấp độ của từng từ lấy từ Oxford 3000.

## Kiểm thử

```
flutter test
```

92 test: SM-2, dựng quiz và phạm vi ra đề, thống kê, sao lưu, nạp bài học từ dữ liệu Oxford (mọi từ thuộc đúng một bài), gom bộ từ theo nhóm › chủ đề, phiên flashcard (lật, chấm, hoàn thành), chuỗi ngày học, luồng đăng nhập Google (bắt buộc, thất bại, đăng xuất), quên mật khẩu, cảnh báo ghi đè sao lưu, thêm từ và các màn hình chính. Test dùng repository, dịch vụ đăng nhập và đám mây giả nên không cần mạng hay Firebase; riêng `account_test.dart` chạy trên SQLite thật (`sqflite_common_ffi`) để kiểm tra việc tách dữ liệu theo tài khoản, sửa dữ liệu cũ và từ hay sai.

## Hạn chế đã biết

- Mới thử trên **máy ảo Android**; chưa thử trên điện thoại thật, iOS hay web.
- Phân loại chủ đề tự động nên có từ xếp chưa hợp lý (ví dụ từ nhiều nghĩa). Một số chủ đề ở cấp cao có ít từ.
- Thông báo chuỗi ngày chỉ hoạt động khi bạn bật "Thông báo chuỗi ngày học" và cấp quyền thông báo; chưa thử trên điện thoại thật.
- Đăng ký bằng email, sao lưu và khôi phục Firestore đã thử với một project Firebase thật trên máy ảo; email đặt lại mật khẩu và đăng nhập Google chưa được thử lại ở bản này.
- Dữ liệu do AI soạn (nghĩa, ví dụ, chủ đề) cần người có chuyên môn rà soát trước khi dùng chính thức. 
- Máy đã cài bản trước: các bộ cũ ("Oxford 3000 - A1", "Chủ đề: X") được thay bằng cấu trúc bài học mới, trừ bộ nào bạn đã học hoặc đánh dấu yêu thích từ.

## Xử lý sự cố thường gặp

- **Gradle báo `PKIX path building failed` hoặc không tải được plugin:** phần mềm diệt virus đang quét HTTPS (ví dụ Avast Web Shield) làm Java không tin chứng chỉ. Tắt tạm tính năng quét HTTPS khi build, hoặc cho Java tin chứng chỉ gốc của phần mềm đó.
- **Đăng nhập Google báo lỗi `ApiException: 10` hoặc `sign_in_failed`:** thiếu hoặc sai SHA-1/SHA-256 trong Firebase, hoặc `google-services.json` cũ; làm lại bước 3 và 6–7 ở trên.
- **Lỗi build liên quan `desugar` / `flutter_local_notifications`:** đã bật `coreLibraryDesugaring` trong `android/app/build.gradle.kts`.
- **Máy ảo không phát âm:** cài/bật Google Text-to-Speech trong cài đặt máy ảo.
- **Màn hình Flutter đen trên máy ảo:** khởi động máy ảo với `-gpu host`.
- **Không nhận thông báo:** cấp quyền thông báo cho ứng dụng (Android 13+); thông báo dùng lịch gần đúng nên có thể lệch vài phút.
