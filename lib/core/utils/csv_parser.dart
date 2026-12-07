/// Bộ đọc CSV tối giản (hỗ trợ dấu ngoặc kép, dấu phẩy và xuống dòng trong ô).
class CsvParser {
  CsvParser._();

  /// Tách [text] thành các dòng, mỗi dòng là danh sách ô.
  /// Bỏ qua dòng trống hoàn toàn.
  static List<List<String>> parse(String text) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;

    void endCell() {
      row.add(cell.toString());
      cell.clear();
    }

    void endRow() {
      endCell();
      if (!(row.length == 1 && row.first.trim().isEmpty)) rows.add(row);
      row = <String>[];
    }

    final s = text.startsWith('﻿') ? text.substring(1) : text;
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (inQuotes) {
        if (c == '"') {
          if (i + 1 < s.length && s[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cell.write(c);
        }
      } else if (c == '"') {
        inQuotes = true;
      } else if (c == ',') {
        endCell();
      } else if (c == '\n') {
        endRow();
      } else if (c == '\r') {
        // bỏ qua, xử lý ở '\n'
      } else {
        cell.write(c);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }
}
