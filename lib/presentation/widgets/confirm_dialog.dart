import 'package:flutter/material.dart';

import '../providers/locale_provider.dart';

/// Hộp thoại xác nhận (dùng khi xóa). Trả về true nếu người dùng đồng ý.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(context.tr('Hủy', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel ?? context.tr('Xóa', 'Delete')),
        ),
      ],
    ),
  );
  return result ?? false;
}
