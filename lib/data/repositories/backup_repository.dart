import '../models/deck_backup.dart';

abstract class BackupRepository {
  Future<List<DeckBackup>> exportAll();

  /// Xóa toàn bộ bộ từ/từ vựng hiện có và thay bằng [data].
  Future<void> replaceAll(List<DeckBackup> data);
}
