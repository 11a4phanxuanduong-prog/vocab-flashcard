import 'package:flutter/material.dart';

import '../../providers/locale_provider.dart';
import '../../../core/constants/app_constants.dart';

/// Nguồn gốc và giấy phép của dữ liệu từ vựng trong ứng dụng.
class DataSourcesScreen extends StatelessWidget {
  const DataSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget block(String title, List<Widget> children) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                ...children,
              ],
            ),
          ),
        );

    Widget text(String s) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(s, style: theme.textTheme.bodySmall),
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Nguồn dữ liệu học tập', 'Data sources'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              block('Từ vựng Oxford 3000', [
                text('Danh sách từ: The Oxford 3000 (Oxford University Press), chia theo cấp CEFR A1–B2.'),
                text('Phiên âm: từ điển Anh–Việt thichhoc.com (thichhoc-dict), giấy phép CC BY-SA 4.0, '
                    'nguồn gốc WordNet 3.1 (Princeton), CMUdict (CMU), Wiktionary; đã chỉnh sửa.'),
                text('Nghĩa tiếng Việt và câu ví dụ: do AI tạo, có đối chiếu với từ điển trên, chưa được con người kiểm duyệt đầy đủ.'),
              ]),
              block('Chủ đề và bài học', [
                text('Mọi từ được xếp vào một chủ đề và một bài khoảng 10 từ (cấp độ › chủ đề › bài). '
                    'Trong cùng cấp và chủ đề, các từ xếp theo A-Z rồi chia đều thành các bài.'),
                text('Chủ đề của từ được suy ra tự động từ nhóm nghĩa của nghĩa phổ biến nhất của từ trong '
                    'WordNet 3.0 (Princeton University), ví dụ nhóm "người", "thức ăn", "động vật". '
                    'Cách này có thể xếp sai với từ nhiều nghĩa. Từ loại tính từ, trạng từ và từ chức năng '
                    'được xếp theo loại từ.'),
                text('Tám chủ đề do bạn chọn từ trước (Con người & gia đình, Thức ăn & đồ uống, Du lịch, Công việc, '
                    'Sức khỏe, Công nghệ, Trường học, Mua sắm) được giữ nguyên cho các từ đã được AI xếp vào đó.'),
                text('15 từ ngoài Oxford 3000 (nhóm "Từ vựng mở rộng") do AI soạn, chưa được con người kiểm duyệt.'),
                text('WordNet Release 3.0 © Princeton University. Giấy phép cho phép dùng, sao chép, sửa đổi và phân phối '
                    'miễn phí với điều kiện giữ nguyên thông báo bản quyền (xem docs/WORDNET_LICENSE.txt trong mã nguồn).'),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
