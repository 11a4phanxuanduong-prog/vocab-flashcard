import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'app_providers.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/sqlite_backup_repository.dart';
import 'data/repositories/sqlite_deck_repository.dart';
import 'data/repositories/sqlite_import_repository.dart';
import 'data/repositories/sqlite_quiz_repository.dart';
import 'data/repositories/sqlite_study_repository.dart';
import 'data/repositories/sqlite_word_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/cloud_sync_service.dart';
import 'data/services/image_service.dart';
import 'data/services/oxford_importer.dart';
import 'data/services/topic_importer.dart';
import 'data/services/reminder_service.dart';
import 'data/services/tts_service.dart';
import 'firebase_options.dart';
import 'presentation/providers/theme_provider.dart';

/// Khởi tạo Firebase. Trả về false nếu chưa cấu hình (ứng dụng chạy ngoại tuyến).
Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 20));
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseReady = await _initFirebase();

  final settingsRepository = SettingsRepository();
  final themeProvider = ThemeProvider(settingsRepository);
  await themeProvider.load();

  final db = DatabaseHelper.instance;
  final studyRepository = SqliteStudyRepository(db);
  final backupRepository = SqliteBackupRepository(db);

  // Nạp Oxford 3000 ở lần chạy đầu. Lỗi ở bước này không được làm app dừng.
  final oxfordImporter = OxfordImporter(SqliteImportRepository(db));
  // Chạy nền để không chặn việc hiện giao diện; xong thì các provider tự tải lại.
  final initialImport = () async {
    try {
      await oxfordImporter.importIfFirstRun();
    } catch (_) {}
    try {
      await TopicImporter(SqliteImportRepository(db)).importIfFirstRun();
    } catch (_) {}
  }();

  final reminderService = LocalReminderService(settingsRepository, studyRepository);
  await reminderService.init().timeout(const Duration(seconds: 3), onTimeout: () {});

  final deps = AppDependencies(
    settingsRepository: settingsRepository,
    deckRepository: SqliteDeckRepository(db),
    wordRepository: SqliteWordRepository(db),
    studyRepository: studyRepository,
    quizRepository: SqliteQuizRepository(db),
    backupRepository: backupRepository,
    authService: firebaseReady ? FirebaseAuthService() : NoopAuthService(),
    syncService: firebaseReady
        ? FirestoreSyncService(backupRepository)
        : NoopCloudSyncService(),
    reminderService: reminderService,
    imageService: DeviceImageService(),
    ttsService: TtsService(),
  );

  runApp(
    MultiProvider(
      providers: [
        ...buildAppProviders(
          themeProvider: themeProvider,
          deps: deps,
          initialImport: initialImport,
        ),
        Provider<OxfordImporter>.value(value: oxfordImporter),
      ],
      child: const VocabApp(),
    ),
  );
}
