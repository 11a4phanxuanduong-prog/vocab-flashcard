String _two(int n) => n.toString().padLeft(2, '0');

String formatDateTime(DateTime d) =>
    '${_two(d.day)}/${_two(d.month)}/${d.year} ${_two(d.hour)}:${_two(d.minute)}';

String formatDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// 1 -> "1 ngày", 45 -> "1 tháng", 400 -> "1 năm".
String formatInterval(int days) {
  if (days < 30) return '$days ngày';
  if (days < 365) return '${(days / 30).round()} tháng';
  return '${(days / 365).round()} năm';
}
