import 'package:shared_preferences/shared_preferences.dart';

import '../models/reminder_config.dart';

/// Lưu/đọc cài đặt của người dùng bằng SharedPreferences.
/// UI và Provider không truy cập SharedPreferences trực tiếp mà đi qua lớp này.
class SettingsRepository {
  static const String _kThemeMode = 'theme_mode';
  static const String _kPalette = 'theme_palette';
  static const String _kLanguage = 'app_language';
  static const String _kOnboarded = 'onboarding_done';
  static const String _kDailyGoal = 'daily_goal';
  static const String _kDisplayName = 'display_name';
  static const String _kAvatarPath = 'avatar_path';
  static const String _kLastBackup = 'last_backup';
  static const String _kRemDaily = 'reminder_daily';
  static const String _kRemDue = 'reminder_due';
  static const String _kRemStreak = 'reminder_streak';
  static const String _kRemHour = 'reminder_hour';
  static const String _kRemMinute = 'reminder_minute';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ---- Giao diện
  Future<String?> getThemeMode() async => (await _prefs).getString(_kThemeMode);

  Future<void> setThemeMode(String value) async =>
      (await _prefs).setString(_kThemeMode, value);

  Future<String?> getPalette() async => (await _prefs).getString(_kPalette);

  Future<void> setPalette(String value) async =>
      (await _prefs).setString(_kPalette, value);

  Future<String?> getLanguage() async => (await _prefs).getString(_kLanguage);

  Future<void> setLanguage(String value) async =>
      (await _prefs).setString(_kLanguage, value);

  Future<bool> getOnboardingDone() async =>
      (await _prefs).getBool(_kOnboarded) ?? false;

  Future<void> setOnboardingDone() async =>
      (await _prefs).setBool(_kOnboarded, true);

  // ---- Mục tiêu học
  Future<int> getDailyGoal() async => (await _prefs).getInt(_kDailyGoal) ?? 10;

  Future<void> setDailyGoal(int value) async =>
      (await _prefs).setInt(_kDailyGoal, value);

  // ---- Hồ sơ
  Future<String> getDisplayName() async =>
      (await _prefs).getString(_kDisplayName) ?? '';

  Future<void> setDisplayName(String value) async =>
      (await _prefs).setString(_kDisplayName, value);

  Future<String?> getAvatarPath() async =>
      (await _prefs).getString(_kAvatarPath);

  Future<void> setAvatarPath(String? value) async {
    final p = await _prefs;
    if (value == null) {
      await p.remove(_kAvatarPath);
    } else {
      await p.setString(_kAvatarPath, value);
    }
  }

  // ---- Sao lưu
  Future<DateTime?> getLastBackup() async {
    final ms = (await _prefs).getInt(_kLastBackup);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastBackup(DateTime value) async =>
      (await _prefs).setInt(_kLastBackup, value.millisecondsSinceEpoch);

  // ---- Nhắc học
  Future<ReminderConfig> getReminderConfig() async {
    final p = await _prefs;
    return ReminderConfig(
      dailyEnabled: p.getBool(_kRemDaily) ?? false,
      dueEnabled: p.getBool(_kRemDue) ?? false,
      streakEnabled: p.getBool(_kRemStreak) ?? false,
      hour: p.getInt(_kRemHour) ?? 20,
      minute: p.getInt(_kRemMinute) ?? 0,
    );
  }

  Future<void> saveReminderConfig(ReminderConfig c) async {
    final p = await _prefs;
    await p.setBool(_kRemDaily, c.dailyEnabled);
    await p.setBool(_kRemDue, c.dueEnabled);
    await p.setBool(_kRemStreak, c.streakEnabled);
    await p.setInt(_kRemHour, c.hour);
    await p.setInt(_kRemMinute, c.minute);
  }
}
