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

/// Cấu trúc Firestore: users/{uid}/decks/{deckKey}
/// Mỗi tài liệu là một bộ từ kèm mảng các từ (nhỏ hơn giới hạn 1MB/tài liệu).
class FirestoreSyncService implements CloudSyncService {
  FirestoreSyncService(this._backups, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  static const Duration _timeout = Duration(seconds: 20);

  final BackupRepository _backups;
  final FirebaseFirestore _db;

  @override
  bool get isAvailable => true;

  CollectionReference<Map<String, dynamic>> _decks(String uid) =>
      _db.collection('users').doc(uid).collection('decks');

  @override
  Future<int> backup(String uid) async {
    try {
      final data = await _backups.exportAll();
      final col = _decks(uid);
      final existing = await col.get().timeout(_timeout);

      final batch = _db.batch();
      final keep = <String>{};
      for (final d in data) {
        final key = 'deck_${d.deck.id}';
        keep.add(key);
        batch.set(col.doc(key), d.toJson());
      }
      for (final doc in existing.docs) {
        if (!keep.contains(doc.id)) batch.delete(doc.reference);
      }
      batch.set(
        _db.collection('users').doc(uid),
        {'lastBackupAt': FieldValue.serverTimestamp(), 'deckCount': data.length},
        SetOptions(merge: true),
      );
      await batch.commit().timeout(_timeout);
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
      await _backups.replaceAll(data);
      return data.length;
    } on TimeoutException {
      throw const SyncException(
        'Hết thời gian chờ. Kiểm tra kết nối mạng rồi thử lại.',
      );
    } on FirebaseException catch (e) {
      throw SyncException(_message(e.code));
    }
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
