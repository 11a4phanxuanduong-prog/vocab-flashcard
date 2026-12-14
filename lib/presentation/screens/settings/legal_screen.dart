import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../providers/locale_provider.dart';

enum LegalPage { privacy, terms }

/// Chính sách quyền riêng tư và điều khoản sử dụng (nội dung ngắn, song ngữ).
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.page});

  final LegalPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPrivacy = page == LegalPage.privacy;
    final title = isPrivacy
        ? context.tr('Chính sách quyền riêng tư', 'Privacy Policy')
        : context.tr('Điều khoản sử dụng', 'Terms and Conditions');

    final sections = isPrivacy ? _privacy(context) : _terms(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final s in sections) ...[
                Text(s.$1, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(s.$2, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<(String, String)> _privacy(BuildContext c) => [
        (
          c.tr('Dữ liệu lưu ở đâu', 'Where your data lives'),
          c.tr(
            'Bộ từ, tiến độ học và cài đặt được lưu ngay trên điện thoại của bạn.',
            'Your decks, study progress and settings are stored on your phone.',
          ),
        ),
        (
          c.tr('Đăng nhập', 'Sign-in'),
          c.tr(
            'Ứng dụng dùng Google (Firebase Authentication) để nhận biết tài khoản. '
                'Chúng tôi chỉ đọc tên, email và ảnh đại diện mà Google cung cấp.',
            'The app uses Google sign-in (Firebase Authentication) to identify your account. '
                'We only read the name, email and photo Google provides.',
          ),
        ),
        (
          c.tr('Sao lưu đám mây', 'Cloud backup'),
          c.tr(
            'Chỉ khi bạn chọn "Sao lưu", dữ liệu học được gửi lên Cloud Firestore trong '
                'khu vực riêng gắn với tài khoản của bạn. Người khác không đọc được.',
            'Only when you tap "Back up" is your study data sent to Cloud Firestore, in a '
                'private area tied to your account. Other users cannot read it.',
          ),
        ),
        (
          c.tr('Quảng cáo và chia sẻ', 'Ads and sharing'),
          c.tr(
            'Ứng dụng không có quảng cáo và không bán hay chia sẻ dữ liệu của bạn.',
            'The app has no ads and does not sell or share your data.',
          ),
        ),
        (
          c.tr('Đồ án học tập', 'Course project'),
          c.tr(
            'VocabUp là sản phẩm của một đồ án môn học, chưa phải dịch vụ thương mại.',
            'VocabUp is a course project, not a commercial service.',
          ),
        ),
      ];

  List<(String, String)> _terms(BuildContext c) => [
        (
          c.tr('Sử dụng', 'Use of the app'),
          c.tr(
            'Bạn được dùng ứng dụng miễn phí cho mục đích học tập cá nhân.',
            'You may use the app free of charge for personal study.',
          ),
        ),
        (
          c.tr('Nội dung từ vựng', 'Vocabulary content'),
          c.tr(
            'Danh sách từ lấy từ Oxford 3000. Nghĩa tiếng Việt và câu ví dụ do AI tạo và '
                'chưa được kiểm duyệt đầy đủ, có thể còn sai sót. Xem mục "Nguồn dữ liệu" trong Cài đặt.',
            'Word lists come from the Oxford 3000. Vietnamese meanings and examples are '
                'AI-generated and not fully reviewed, so mistakes are possible. See "Data sources" in Settings.',
          ),
        ),
        (
          c.tr('Không bảo đảm', 'No warranty'),
          c.tr(
            'Ứng dụng được cung cấp "nguyên trạng". Hãy sao lưu nếu dữ liệu quan trọng với bạn.',
            'The app is provided "as is". Back up your data if it matters to you.',
          ),
        ),
        (
          c.tr('Thay đổi', 'Changes'),
          c.tr(
            'Điều khoản có thể được cập nhật khi ứng dụng thay đổi.',
            'These terms may be updated as the app changes.',
          ),
        ),
      ];
}
