import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

abstract class ImageService {
  /// Cho người dùng chọn ảnh từ thư viện, chép vào thư mục riêng của app và
  /// trả về đường dẫn mới. null nếu hủy hoặc lỗi.
  Future<String?> pickAndSave({String prefix = 'img'});
}

class DeviceImageService implements ImageService {
  @override
  Future<String?> pickAndSave({String prefix = 'img'}) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) return null;

      final docs = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(docs.path, 'images'));
      await folder.create(recursive: true);
      final dest = p.join(
        folder.path,
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(dest);
      return dest;
    } catch (_) {
      return null;
    }
  }
}
