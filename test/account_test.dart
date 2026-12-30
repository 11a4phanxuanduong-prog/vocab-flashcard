import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vocab_flashcard/core/utils/sm2.dart';
import 'package:vocab_flashcard/data/database/database_helper.dart';
import 'package:vocab_flashcard/data/repositories/settings_repository.dart';
import 'package:vocab_flashcard/data/repositories/sqlite_backup_repository.dart';
import 'package:vocab_flashcard/data/repositories/sqlite_import_repository.dart';
import 'package:vocab_flashcard/data/repositories/sqlite_study_repository.dart';
import 'package:vocab_flashcard/data/services/account_store.dart';
import 'package:vocab_flashcard/data/services/cloud_sync_service.dart';
import 'package:vocab_flashcard/data/services/oxford_importer.dart';
import 'package:vocab_flashcard/presentation/providers/auth_provider.dart';
import 'package:vocab_flashcard/presentation/providers/deck_provider.dart';
import 'package:vocab_flashcard/presentation/providers/progress_tracker.dart';
import 'package:vocab_flashcard/presentation/providers/settings_provider.dart';
import 'package:vocab_flashcard/presentation/providers/sync_provider.dart';

import 'support/fakes.dart';

const _head = 'word,phonetic,partOfSpeech,meaning,example,level,topic,lesson\n';
const _oldCsv = '${_head}lead,/lɛd/,v,dẫn dắt,He leads.,A1,Công việc,1\n'
    'boss,/bɔs/,n,sếp,My boss.,A1,Công việc,1\n'
    'queen,/kwin/,n,nữ hoàng,The queen.,A1,Động vật,1\n'
    'cat,/kæt/,n,con mèo,A cat.,A1,Động vật,1\n'
    'king,/kɪŋ/,n,vua,The king.,A1,Con người,1\n';
final _newCsv = _oldCsv
    .replaceFirst('/lɛd/', '/lid/')
    .replaceFirst('The queen.,A1,Động vật', 'The queen.,A1,Con người');

class _Bundle extends CachingAssetBundle {
  _Bundle(this.csv);

  String csv;

  @override
  Future<ByteData> load(String key) => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async => csv;
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final db = DatabaseHelper.instance;
  final study = SqliteStudyRepository(db);
  final backups = SqliteBackupRepository(db);
  final now = DateTime(2026, 12, 9, 10);
  late Directory dir;
  late SettingsRepository settings;
  late _Bundle bundle;
  late AccountStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = await Directory.systemTemp.createTemp('vocab_test');
    await databaseFactory.setDatabasesPath(dir.path);
    settings = SettingsRepository();
    bundle = _Bundle(_newCsv);
    store = AccountStore(
      database: db,
      settings: settings,
      importer: OxfordImporter(SqliteImportRepository(db), bundle: bundle),
    );
  });

  tearDown(() async {
    await db.useAccount(null);
    await dir.delete(recursive: true);
  });

  Future<void> learnOne() async {
    final w = (await study.getNewWords(limit: 1)).single;
    await study.applyReview(
      Sm2.apply(w, ReviewRating.good, now),
      rating: ReviewRating.good,
      source: 'flashcard',
      at: now,
    );
  }

  /// Mở tài khoản và chờ nạp xong bộ từ có sẵn.
  Future<void> open(String? uid) async {
    await store.open(uid);
    await store.open(uid);
  }

  test('mỗi tài khoản có tiến độ và hồ sơ riêng, đăng nhập lại thì còn nguyên', () async {
    await open('A');
    await settings.setDisplayName('An');
    await learnOne();
    expect(await study.countStudiedOn(now), 1);

    await open(null);
    expect(await study.countStudiedOn(now), 0);

    await open('B');
    expect(await study.countStudiedOn(now), 0);
    expect(await study.countNew(), 5);
    expect(await settings.getDisplayName(), '');
    expect((await backups.exportHistory()).logs, isEmpty);

    await open('A');
    expect(await study.countStudiedOn(now), 1);
    expect(await settings.getDisplayName(), 'An');
  });

  test('đổi tài khoản khi đang nạp dữ liệu: mỗi bên vẫn đủ từ, không trùng', () async {
    final first = store.open('A');
    final second = store.open('B');
    await Future.wait([first, second]);
    await open('B');
    expect(await study.countNew(), 5);
    await open('A');
    expect(await study.countNew(), 5);
  });

  test('dữ liệu chung của bản cũ thuộc về tài khoản đăng nhập đầu tiên', () async {
    // Dựng kho kiểu cũ: một tệp chung và các mốc không gắn tài khoản.
    await open('cu');
    await learnOne();
    await open(null);
    await File(p.join(dir.path, 'vocab_flashcard_cu.db'))
        .rename(p.join(dir.path, 'vocab_flashcard.db'));
    SharedPreferences.setMockInitialValues({
      'oxford_lessons_imported_v4': true,
      'oxford_legacy_migrated_v4': true,
      'display_name': 'An',
    });

    await open('A');
    expect(await study.countStudiedOn(now), 1);
    expect(await study.countNew(), 4);
    expect(await settings.getDisplayName(), 'An');

    await open('B');
    expect(await study.countStudiedOn(now), 0);
    expect(await settings.getDisplayName(), '');
  });

  test('sửa phiên âm, chủ đề trong máy đã nạp dữ liệu cũ mà giữ tiến độ', () async {
    bundle.csv = _oldCsv;
    await open('A');
    final database = await db.database;
    await database.update('words', {'repetitions': 4}, where: "word IN ('lead', 'queen')");
    await database.update('words', {'phonetic': '/tự sửa/'}, where: "word = 'boss'");

    bundle.csv = _newCsv;
    final importer = OxfordImporter(SqliteImportRepository(db), bundle: bundle);
    expect(await importer.fixData(), 2);
    expect(await importer.fixData(), 0);

    final rows = await database.rawQuery(
      'SELECT w.word, w.phonetic, w.repetitions, d.topic, d.description '
      'FROM words w JOIN decks d ON d.id = w.deck_id',
    );
    Map<String, Object?> row(String w) => rows.firstWhere((r) => r['word'] == w);
    expect(rows.length, 5);
    expect(row('lead')['phonetic'], '/lid/');
    expect(row('lead')['repetitions'], 4);
    expect(row('queen')['topic'], 'Con người');
    expect(row('queen')['repetitions'], 4);
    expect(row('king')['description'], contains('2 từ'));
    expect(row('boss')['phonetic'], '/tự sửa/');
  });

  test('từ hay sai: sai từ 2 lần, chưa thuộc, sai nhiều xếp trước', () async {
    await open('A');
    final words = await study.getNewWords(limit: 4);
    Future<void> miss(int i, int times, {int mastery = 1}) async {
      for (var k = 0; k < times; k++) {
        await study.applyReview(
          Sm2.apply(words[i], ReviewRating.forgot, now).copyWith(mastery: mastery),
          rating: ReviewRating.forgot,
          source: 'quiz',
          at: now,
        );
      }
    }

    await miss(0, 2);
    await miss(1, 3);
    await miss(2, 1);
    await miss(3, 5, mastery: 2);
    final hard = await study.getHardWords();
    expect(hard.map((h) => (h.word.word, h.wrongCount)), [
      (words[1].word, 3),
      (words[0].word, 2),
    ]);
  });

  test('đăng nhập chỉ xong khi kho của đúng tài khoản đã mở', () async {
    final opened = <String?>[];
    final auth = AuthProvider(
      FakeAuthService(signedIn: false, uidOf: (email) => email.split('@').first),
      onAccountChanged: (uid) async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        opened.add(uid);
      },
    );
    expect(await auth.signInWithEmail('a@x.vn', '123456'), isNull);
    expect(opened.last, 'a');
    await auth.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await auth.signInWithEmail('b@x.vn', '123456'), isNull);
    expect(opened, [null, 'a', null, 'b']);
  });

  group('cảnh báo ghi đè bản sao lưu', () {
    late FakeCloudSync cloud;
    late SyncProvider sync;
    late int asked;

    setUp(() {
      final env = TestEnv();
      cloud = FakeCloudSync();
      asked = 0;
      sync = SyncProvider(
        service: cloud,
        auth: AuthProvider(env.auth),
        settings: SettingsProvider(settings, env.reminders),
        decks: DeckProvider(env.deckRepository, env.words),
        tracker: ProgressTracker(),
      );
    });

    Future<String?> backup({bool overwrite = false}) => sync.backup(
          confirmOverwrite: (_) async {
            asked++;
            return overwrite;
          },
        );

    test('chưa có bản nào, hoặc bản trên mây do máy này tạo: không hỏi', () async {
      expect(await backup(), contains('Đã sao lưu'));
      expect(await backup(), contains('Đã sao lưu'));
      expect(asked, 0);
      expect(cloud.backups, 2);
    });

    test('bản trên mây máy này chưa có: hỏi trước, từ chối thì giữ nguyên', () async {
      cloud.stored = const CloudBackupInfo(id: 'may-khac');
      expect(await backup(), isNull);
      expect(asked, 1);
      expect(cloud.stored!.id, 'may-khac');

      expect(await backup(overwrite: true), contains('Đã sao lưu'));
      expect(cloud.backups, 1);
    });

    test('bản từ phiên bản cũ không có mã: vẫn hỏi', () async {
      cloud.stored = const CloudBackupInfo();
      expect(await backup(), isNull);
      expect(asked, 1);
    });

    test('đã khôi phục thì sao lưu tiếp không hỏi nữa', () async {
      cloud.stored = const CloudBackupInfo(id: 'may-khac');
      expect(await sync.restore(), contains('Đã khôi phục'));
      expect(await backup(), contains('Đã sao lưu'));
      expect(asked, 0);
    });
  });
}
