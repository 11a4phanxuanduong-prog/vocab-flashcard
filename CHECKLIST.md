# Danh sách kiểm tra tính năng (chạy thử trên máy)

Chạy `flutter run` từ `C:\dev\vocab_flashcard` (đường dẫn không dấu), đi lần lượt từng mục và đánh dấu `[x]`.
Ghi chú "Test: có" nghĩa là phần logic đã có test tự động (`flutter test`, 40 test). Giao diện thật, Firebase và thông báo **chưa được thử trên máy**.

## 0. Cấu hình Firebase (làm trước, bắt buộc)
- [ ] Tạo project Firebase, bật đăng nhập **Google**, thêm SHA-1 và SHA-256 của máy (xem README, mục "Cấu hình Firebase và đăng nhập Google").
- [ ] Chạy `flutterfire configure` để thay file tạm `lib/firebase_options.dart`.
- [ ] Chưa cấu hình: màn hình đăng nhập báo "chưa được cấu hình Firebase" và không vào được app. *(Test: có)*

## 1. Đăng nhập Google (bắt buộc)
- [ ] Mở app lần đầu: hiện màn hình Đăng nhập, chỉ có nút "Tiếp tục với Google" (không có ô email/mật khẩu, không có đăng ký). *(Test: có)*
- [ ] Bấm nút, chọn tài khoản Google, đăng nhập xong vào thẳng app. *(Test: có, bằng đăng nhập giả)*
- [ ] Hủy đăng nhập: hiện "Bạn đã hủy đăng nhập Google", vẫn ở màn đăng nhập. *(Test: có)*
- [ ] Tắt app mở lại: vẫn đăng nhập, không hỏi lại.
- [ ] Cài đặt > Tài khoản: thấy email Google; "Đăng xuất" đưa về màn đăng nhập. *(Test: có)*
- [ ] **Không còn mã PIN**: không có màn hình khóa, không có mục Bảo mật trong Cài đặt. *(Test: có)*

## 2. Khởi động và nền tảng
- [ ] App mở nhanh, không đứng ở splash quá vài giây.
- [ ] Lần chạy đầu: có các bộ Oxford 3000 (A1, A2, B1, B2) và các bộ chủ đề.
- [ ] Mở lại app: dữ liệu và tiến độ còn nguyên.
- [ ] Giao diện Sáng / Tối / Hệ thống đổi đúng. *(Test: có)*
- [ ] Thanh dưới có 5 tab: Bộ từ, Học, Quiz, Thống kê, Cài đặt (không còn tab Kỹ năng). *(Test: có)*

## 3. Bộ từ vựng (tab Bộ từ)
- [ ] Thấy các nhóm lớn "Từ vựng A1 / A2 / B1 / B2 / mở rộng", bấm vào gập/mở được.
- [ ] Trong "Từ vựng A1" có các chủ đề nhỏ (Gia đình, Thức ăn, Trường học...) và bộ Oxford 3000 - A1. *(Test: có)*
- [ ] Bộ tự tạo nằm ở trên, ngoài các nhóm.
- [ ] Tạo, sửa, xóa bộ từ (xóa có hỏi xác nhận); tìm kiếm theo tên bộ và theo từ, nhóm có kết quả tự mở.
- [ ] Mở một bộ: xem, thêm / sửa / xóa từ, đánh dấu yêu thích, nghe phát âm.
- [ ] Các chủ đề ghi "Do AI soạn, chưa kiểm duyệt".

## 4. Học flashcard và Quiz
- [ ] Học: lật thẻ, đánh giá mức nhớ; lịch ôn SM-2 thay đổi. *(Test: có)*
- [ ] Quiz: các chế độ (chọn nghĩa, chọn từ, điền từ), xem kết quả. *(Test: có)*
- [ ] Tên bộ trong bộ lọc hiện đầy đủ, ví dụ "Từ vựng A1 › Gia đình".

## 5. Thống kê và nhắc học
- [ ] Thống kê: số từ đã học, chuỗi ngày, biểu đồ cập nhật. *(Test: có)*
- [ ] Nhắc học: cấp quyền thông báo, nhận thông báo đúng giờ.

## 6. Tài khoản, sao lưu
- [ ] Hồ sơ: đổi tên, ảnh đại diện, mục tiêu từ mỗi ngày.
- [ ] Sao lưu lên đám mây, rồi khôi phục (cần Firestore và Rules như README).

## 7. Nguồn dữ liệu
- [ ] Cài đặt > "Nguồn dữ liệu học tập": có khối Oxford 3000 và Từ vựng theo chủ đề.

## 8. Trước khi nộp
- [ ] Nhờ người có chuyên môn rà soát nội dung do AI soạn (từ vựng chủ đề, nghĩa, ví dụ).
- [ ] Thư mục sao lưu phần Kỹ năng cũ: `C:\dev\vocab_flashcard_backup_ky_nang` (ngoài dự án, không nộp kèm).
