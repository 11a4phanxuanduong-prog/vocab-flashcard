import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'data/repositories/backup_repository.dart';
import 'data/repositories/deck_repository.dart';
import 'data/repositories/quiz_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/study_repository.dart';
import 'data/repositories/word_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/cloud_sync_service.dart';
import 'data/services/image_service.dart';
import 'data/services/reminder_service.dart';
import 'data/services/tts_service.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/deck_provider.dart';
import 'presentation/providers/locale_provider.dart';
import 'presentation/providers/progress_tracker.dart';
import 'presentation/providers/quiz_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/stats_provider.dart';
import 'presentation/providers/study_provider.dart';
import 'presentation/providers/sync_provider.dart';
import 'presentation/providers/theme_provider.dart';

/// Toàn bộ phụ thuộc bên ngoài (CSDL, Firebase, thông báo...) của ứng dụng.
/// Tách ra để test có thể thay bằng bản giả.
class AppDependencies {
  AppDependencies({
    required this.settingsRepository,
    required this.deckRepository,
    required this.wordRepository,
    required this.studyRepository,
    required this.quizRepository,
    required this.backupRepository,
    required this.authService,
    required this.syncService,
    required this.reminderService,
    required this.imageService,
    required this.ttsService,
  });

  final SettingsRepository settingsRepository;
  final DeckRepository deckRepository;
  final WordRepository wordRepository;
  final StudyRepository studyRepository;
  final QuizRepository quizRepository;
  final BackupRepository backupRepository;
  final AuthService authService;
  final CloudSyncService syncService;
  final ReminderService reminderService;
  final ImageService imageService;
  final TtsService ttsService;
}

List<SingleChildWidget> buildAppProviders({
  required ThemeProvider themeProvider,
  required AppDependencies deps,
  Future<void> Function(String? uid, {void Function()? onImported})? openAccount,
  Future<void> Function()? afterRestore,
}) {
  final tracker = ProgressTracker();
  final locale = LocaleProvider(
    deps.settingsRepository,
    onChanged: deps.reminderService.reschedule,
  )..load();

  final settings = SettingsProvider(deps.settingsRepository, deps.reminderService);
  final decks = DeckProvider(
    deps.deckRepository,
    deps.wordRepository,
    tracker: tracker,
  );
  final study = StudyProvider(
    repository: deps.studyRepository,
    tracker: tracker,
    dailyGoal: () => settings.dailyGoal,
  );
  final quiz = QuizProvider(
    quizRepository: deps.quizRepository,
    studyRepository: deps.studyRepository,
    tracker: tracker,
    reminders: deps.reminderService,
  );
  final stats = StatsProvider(
    repository: deps.studyRepository,
    tracker: tracker,
    dailyGoal: () => settings.dailyGoal,
  );

  void reload() {
    decks.load();
    study.refresh();
    stats.load();
  }

  Future<void> onAccountChanged(String? uid) async {
    if (openAccount != null) {
      study.setPreparing(uid != null);
      await openAccount(uid, onImported: () {
        study.setPreparing(false);
        reload();
      });
    }
    quiz.reset();
    await settings.load();
    reload();
  }

  final auth = AuthProvider(deps.authService, onAccountChanged: onAccountChanged);
  final sync = SyncProvider(
    service: deps.syncService,
    auth: auth,
    settings: settings,
    decks: decks,
    tracker: tracker,
    afterRestore: afterRestore,
  );

  return [
    ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
    ChangeNotifierProvider<LocaleProvider>.value(value: locale),
    ChangeNotifierProvider<ProgressTracker>.value(value: tracker),
    ChangeNotifierProvider<SettingsProvider>.value(value: settings),
    ChangeNotifierProvider<DeckProvider>.value(value: decks),
    ChangeNotifierProvider<StudyProvider>.value(value: study),
    ChangeNotifierProvider<QuizProvider>.value(value: quiz),
    ChangeNotifierProvider<StatsProvider>.value(value: stats),
    ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ChangeNotifierProvider<SyncProvider>.value(value: sync),
    Provider<SettingsRepository>.value(value: deps.settingsRepository),
    Provider<DeckRepository>.value(value: deps.deckRepository),
    Provider<StudyRepository>.value(value: deps.studyRepository),
    Provider<ReminderService>.value(value: deps.reminderService),
    Provider<WordRepository>.value(value: deps.wordRepository),
    Provider<TtsService>.value(value: deps.ttsService),
    Provider<ImageService>.value(value: deps.imageService),
  ];
}
