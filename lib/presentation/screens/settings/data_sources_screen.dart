import 'package:flutter/material.dart';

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
      appBar: AppBar(title: const Text('Nguồn dữ liệu học tập')),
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
              block('Từ vựng theo chủ đề', [
                text('8 chủ đề nhỏ (Gia đình, Thức ăn, Du lịch...), 480 từ. 96 từ đầu (phiên âm UK, nghĩa, ví dụ) do AI soạn; '
                    '384 từ bổ sung lấy dữ liệu từ danh sách Oxford 3000 ở trên (phiên âm kiểu Mỹ), '
                    'chỉ việc xếp từ vào chủ đề là do AI. Chưa được con người kiểm duyệt.'),
                text('Mỗi chủ đề nhỏ nằm trong nhóm lớn theo cấp độ, ví dụ "Từ vựng A1" > "Gia đình". '
                    'Cấp độ của từng từ lấy từ danh sách Oxford 3000; từ không có trong danh sách '
                    'nằm ở nhóm "Từ vựng mở rộng".'),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
