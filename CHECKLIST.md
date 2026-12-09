# Danh sách kiểm tra tính năng (chạy thử trên máy)

Chạy `flutter run` từ `C:\dev\vocab_flashcard` (đường dẫn không dấu), đi lần lượt từng mục và đánh dấu `[x]`.
Ghi chú "Test: có" nghĩa là phần logic đã có test tự động (`flutter test`, 62 test). Giao diện thật, Firebase và thông báo **chưa được thử trên máy**.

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
- [ ] Lần chạy đầu: nạp xong 3.009 từ chia thành nhóm › chủ đề › bài (máy yếu có thể mất vài chục giây).
- [ ] Mở lại app: dữ liệu và tiến độ còn nguyên.
- [ ] Giao diện Sáng / Tối / Hệ thống đổi đúng. *(Test: có)*
- [ ] Thanh dưới có 4 tab: Bộ từ, Quiz, Thống kê, Cài đặt (không còn tab Học và Kỹ năng). *(Test: có)*

## 3. Bộ từ, bài học và flashcard (tab Bộ từ)
- [ ] Thấy các nhóm "Từ vựng A1 / A2 / B1 / B2 / mở rộng"; A1 có 25 chủ đề, 90 bài, 900 từ.
- [ ] Mở nhóm › mở chủ đề (ví dụ "Con người & gia đình") thấy các nút "Bài 1 · 11 từ"... *(Test: có)*
- [ ] **Chạm một bài là vào ngay flashcard**: tiêu đề "Chủ đề · Bài N", số thẻ "1/11", nút nghe, "Đã mở 0/11 thẻ". *(Test: có)*
- [ ] Lật thẻ hiện nghĩa, loại từ, ví dụ; xuất hiện 4 nút Quên/Khó/Tốt/Dễ kèm số ngày ôn. *(Test: có)*
- [ ] Chấm xong thì sang thẻ kế; "Trước"/"Sau" hoạt động; thẻ cuối hiện "Hoàn thành". *(Test: có)*
- [ ] Hết bài: hộp "Hoàn thành bài học" tổng kết và hiện chuỗi ngày học. *(Test: có)*
- [ ] Bookmark đánh dấu từ yêu thích; menu "…" có Xem và sửa danh sách từ, Xáo trộn, Về thẻ đầu.
- [ ] Thẻ "Ôn hôm nay" (khi có từ đến hạn) mở phiên ôn các từ đó. *(Test: có)*
- [ ] Tạo bộ riêng, thêm/sửa/xóa từ; bộ riêng nằm ở trên các nhóm; chạm vào cũng mở flashcard.
- [ ] Tìm kiếm theo tên bộ/từ: nhóm có kết quả tự mở.
- [ ] Máy đã cài bản cũ: tiến độ học cũ được chuyển sang bài mới, không bị nhân đôi từ. *(đã thử trên emulator)*

## 4. Chuỗi ngày học và thông báo
- [ ] Banner chuỗi ở đầu màn Bộ từ: "Chưa có chuỗi" khi chưa học, "Chuỗi N ngày" khi đã học. *(Test: có)*
- [ ] Học bài đầu tiên trong ngày: hộp chúc mừng "Chuỗi tăng lên N ngày"; mốc 3, 7, 14, 30... có lời chúc riêng. *(Test: có)*
- [ ] Bật "Thông báo chuỗi ngày học" trong Cài đặt và cấp quyền thông báo: nhận thông báo "Chuỗi N ngày liên tiếp" sau bài đầu tiên của ngày.
- [ ] Chưa học hôm nay, đến 21:00: nhận "Chuỗi N ngày sắp mất".
- [ ] Bỏ lỡ một ngày: sáng hôm sau (8:00) nhận "Bạn đã mất chuỗi N ngày"; học trước đó thì thông báo bị hủy.

## 5. Quiz và thống kê
- [ ] Quiz: chọn phạm vi (Tất cả, từng cấp kèm chủ đề, Bộ của tôi), dạng câu hỏi, số câu; xem kết quả. *(Test: có)*
- [ ] Thống kê: số từ, chuỗi ngày, mục tiêu hôm nay, biểu đồ cập nhật sau khi học. *(Test: có)*

## 6. Tài khoản, sao lưu
- [ ] Hồ sơ: đổi tên, ảnh đại diện, mục tiêu từ mỗi ngày.
- [ ] Sao lưu lên đám mây, rồi khôi phục (cần Firestore và Rules như README).

## 7. Nguồn dữ liệu
- [ ] Cài đặt > "Nguồn dữ liệu học tập": có khối Oxford 3000 và "Chủ đề và bài học" (ghi WordNet 3.0).

## 8. Trước khi nộp
- [ ] Nhờ người có chuyên môn rà soát nội dung do AI soạn (từ vựng chủ đề, nghĩa, ví dụ).
- [ ] Thư mục sao lưu phần Kỹ năng cũ: `C:\dev\vocab_flashcard_backup_ky_nang` (ngoài dự án, không nộp kèm).
