import '../models/deck_backup.dart';

abstract class BackupRepository {
  Future<List<DeckBackup>> exportAll();

  Future<HistoryBackup> exportHistory();

  /// Xóa toàn bộ bộ từ/từ vựng hiện có và thay bằng [data].
  /// Nếu có [history] thì lịch sử học và quiz cũng được thay theo; bản sao lưu
  /// cũ không có lịch sử ([history] là null) thì giữ lịch sử trên máy.
  Future<void> replaceAll(List<DeckBackup> data, {HistoryBackup? history});
}
