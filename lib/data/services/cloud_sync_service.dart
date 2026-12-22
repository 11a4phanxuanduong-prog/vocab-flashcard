import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/deck_backup.dart';
import '../repositories/backup_repository.dart';

class SyncException implements Exception {
  const SyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class CloudSyncService {
  bool get isAvailable;

  /// Đẩy toàn bộ bộ từ trên máy lên đám mây (thay thế bản sao lưu cũ).
  Future<int> backup(String uid);

  /// Tải bản sao lưu về và thay thế dữ liệu trên máy. Trả về số bộ từ.
  Future<int> restore(String uid);
}

class NoopCloudSyncService implements CloudSyncService {
  @override
  bool get isAvailable => false;

  @override
  Future<int> backup(String uid) async =>
      throw const SyncException('Chưa cấu hình Firebase.');

  @override
  Future<int> restore(String uid) async =>
      throw const SyncException('Chưa cấu hình Firebase.');
}

/// Cấu trúc Firestore: users/{uid}/decks/{deckKey} và users/{uid}/history/{phần}.
/// Mỗi tài liệu bộ từ kèm mảng các từ; lịch sử học và quiz được chia thành
/// nhiều phần để mỗi tài liệu nhỏ hơn giới hạn 1MB.
class FirestoreSyncService implements CloudSyncService {
  FirestoreSyncService(this._backups, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  static const Duration _timeout = Duration(seconds: 20);
  static const int _historyChunk = 2000;
  static const int _batchSize = 400;

  final BackupRepository _backups;
  final FirebaseFirestore _db;

  @override
  bool get isAvailable => true;

  CollectionReference<Map<String, dynamic>> _decks(String uid) =>
      _db.collection('users').doc(uid).collection('decks');

  CollectionReference<Map<String, dynamic>> _history(String uid) =>
      _db.collection('users').doc(uid).collection('history');

  static Map<String, Map<String, Object?>> _chunks(
    String kind,
    List<Map<String, Object?>> rows,
  ) =>
      {
        for (var i = 0; i < rows.length; i += _historyChunk)
          '${kind}_${i ~/ _historyChunk}': {
            'kind': kind,
            'index': i ~/ _historyChunk,
            'rows': rows.sublist(
              i,
              i + _historyChunk < rows.length ? i + _historyChunk : rows.length,
            ),
          },
      };

  @override
  Future<int> backup(String uid) async {
    try {
      final data = await _backups.exportAll();
      final history = await _backups.exportHistory();
      final col = _decks(uid);
      final historyCol = _history(uid);
      final existing = await col.get().timeout(_timeout);
      final existingHistory = await historyCol.get().timeout(_timeout);

      final sets = <DocumentReference<Map<String, dynamic>>, Map<String, Object?>>{
        for (final d in data) col.doc('deck_${d.deck.id}'): d.toJson(),
        for (final e in _chunks('logs', history.logs).entries)
          historyCol.doc(e.key): e.value,
        for (final e in _chunks('quizzes', history.quizzes).entries)
          historyCol.doc(e.key): e.value,
      };
      final keep = {for (final ref in sets.keys) ref.path};

      // Ghi bản mới trước, xóa bản thừa sau, chia lô để không vượt giới hạn.
      final writes = <void Function(WriteBatch)>[
        for (final e in sets.entries) (b) => b.set(e.key, e.value),
        for (final doc in [...existing.docs, ...existingHistory.docs])
          if (!keep.contains(doc.reference.path)) (b) => b.delete(doc.reference),
        (b) => b.set(
              _db.collection('users').doc(uid),
              {
                'lastBackupAt': FieldValue.serverTimestamp(),
                'deckCount': data.length,
                'hasHistory': true,
              },
              SetOptions(merge: true),
            ),
      ];
      for (var i = 0; i < writes.length; i += _batchSize) {
        final batch = _db.batch();
        for (final write in writes.skip(i).take(_batchSize)) {
          write(batch);
        }
        await batch.commit().timeout(_timeout);
      }
      return data.length;
    } on TimeoutException {
      throw const SyncException(
        'Hết thời gian chờ. Kiểm tra kết nối mạng rồi thử lại.',
      );
    } on FirebaseException catch (e) {
      throw SyncException(_message(e.code));
    }
  }

  @override
  Future<int> restore(String uid) async {
    try {
      final snap = await _decks(uid)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      if (snap.docs.isEmpty) {
        throw const SyncException('Chưa có bản sao lưu nào trên đám mây.');
      }
      final data = snap.docs
          .map((d) => DeckBackup.fromJson(d.data()))
          .toList()
        ..sort((a, b) => b.deck.createdAt.compareTo(a.deck.createdAt));
      await _backups.replaceAll(data, history: await _fetchHistory(uid));
      return data.length;
    } on TimeoutException {
      throw const SyncException(
        'Hết thời gian chờ. Kiểm tra kết nối mạng rồi thử lại.',
      );
    } on FirebaseException catch (e) {
      throw SyncException(_message(e.code));
    }
  }

  /// Trả về null nếu bản sao lưu được tạo trước khi có lịch sử.
  Future<HistoryBackup?> _fetchHistory(String uid) async {
    const server = GetOptions(source: Source.server);
    final meta = await _db
        .collection('users')
        .doc(uid)
        .get(server)
        .timeout(_timeout);
    if (meta.data()?['hasHistory'] != true) return null;

    final snap = await _history(uid).get(server).timeout(_timeout);
    final docs = snap.docs.map((d) => d.data()).toList()
      ..sort((a, b) => (a['index'] as num).compareTo(b['index'] as num));
    List<Map<String, Object?>> rows(String kind) => [
          for (final d in docs.where((d) => d['kind'] == kind))
            for (final row in d['rows'] as List)
              Map<String, Object?>.from(row as Map),
        ];
    return HistoryBackup(logs: rows('logs'), quizzes: rows('quizzes'));
  }

  static String _message(String code) {
    switch (code) {
      case 'unavailable':
        return 'Không có kết nối mạng. Vui lòng thử lại sau.';
      case 'permission-denied':
        return 'Không có quyền truy cập. Hãy kiểm tra Firestore Rules.';
      case 'unauthenticated':
        return 'Bạn cần đăng nhập để dùng chức năng này.';
      default:
        return 'Lỗi đồng bộ ($code). Vui lòng thử lại.';
    }
  }
}
