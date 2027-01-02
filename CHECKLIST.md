# Danh sách kiểm tra tính năng (chạy thử trên máy)

Chạy `flutter run` từ thư mục có đường dẫn không dấu, đi lần lượt từng mục và đánh dấu `[x]`.
Ghi chú "Test: có" nghĩa là phần logic đã có test tự động (`flutter test`, 92 test).

## 0. Cấu hình Firebase (làm trước, bắt buộc)
- [ ] Tạo project Firebase, bật đăng nhập **Google**, thêm SHA-1 và SHA-256 của máy (xem README, mục "Cấu hình Firebase và đăng nhập Google").
- [ ] Chạy `flutterfire configure` để thay file tạm `lib/firebase_options.dart`.
- [ ] Bật thêm **Email/Password** nếu dùng đăng nhập bằng email.

## 1. Đăng nhập (bắt buộc)
- [ ] Mở app lần đầu: hiện màn hình Đăng nhập, có ô email, mật khẩu, nút Google, "Quên mật khẩu?" và Đăng ký. *(Test: có)*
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
- [ ] Thanh dưới có 4 tab: Trang chủ, Học, Thống kê, Cài đặt. *(Test: có)*

## 3. Bộ từ, bài học và flashcard (tab Học)
- [ ] Thấy các nhóm "Từ vựng A1 / A2 / B1 / B2 / mở rộng"; A1 có 25 chủ đề, 90 bài, 900 từ.
- [ ] Mở nhóm › mở chủ đề (ví dụ "Con người & gia đình") thấy các nút "Bài 1 · 11 từ"... *(Test: có)*
- [ ] **Chạm một bài là vào ngay flashcard**: tiêu đề "Chủ đề · Bài N", số thẻ "01 / 11", nút nghe. *(Test: có)*
- [ ] Lật thẻ hiện nghĩa, loại từ, ví dụ; xuất hiện 4 nút Quên/Khó/Tốt/Dễ kèm số ngày ôn. *(Test: có)*
- [ ] Chấm xong thì sang thẻ kế; vuốt ngang để xem thẻ trước/sau. *(Test: có)*
- [ ] Chấm "Quên": từ đó quay lại cuối phiên với nhãn "HỌC LẠI". *(Test: có)*
- [ ] Hết bài: hộp "Hoàn thành bài học" tổng kết và hiện chuỗi ngày học. *(Test: có)*
- [ ] Bookmark đánh dấu từ yêu thích.
- [ ] Trang chủ › "Học hôm nay": gộp từ đến hạn và từ mới, xong thì báo "Đã xong phần của hôm nay". *(Test: có)*
- [ ] Ôn tập › "Hay sai": từ sai từ 2 lần, nút "Luyện từ hay sai". *(Test: có)*
- [ ] Tạo bộ riêng, thêm/sửa/xóa từ; bộ riêng nằm ở trên các nhóm; chạm vào cũng mở flashcard.
- [ ] Tìm kiếm theo tên bộ/từ: nhóm có kết quả tự mở.
- [ ] Máy đã cài bản cũ: tiến độ học cũ được chuyển sang bài mới, không bị nhân đôi từ. *(đã thử trên emulator)*

## 4. Chuỗi ngày học và thông báo
- [ ] Thẻ chuỗi ở Trang chủ: "Chuỗi N ngày". *(Test: có)*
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
- [ ] Cài lại app rồi bấm Sao lưu trước khi khôi phục: phải hiện "Ghi đè bản sao lưu cũ?". *(Test: có)*
- [ ] Đăng xuất, đăng nhập tài khoản khác: tiến độ về 0; đăng nhập lại tài khoản cũ thì tiến độ còn nguyên. *(Test: có)*

## 7. Nguồn dữ liệu
- [ ] Cài đặt > "Nguồn dữ liệu học tập": có khối Oxford 3000 và "Chủ đề và bài học" (ghi WordNet 3.0).

## 8. Trước khi nộp
- [ ] Nhờ người có chuyên môn rà soát nội dung do AI soạn (từ vựng chủ đề, nghĩa, ví dụ).
