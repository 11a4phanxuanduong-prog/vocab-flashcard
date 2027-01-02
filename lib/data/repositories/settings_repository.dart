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

  static const String _kBackupId = 'last_backup_id';

  /// Mục tiêu, hồ sơ và mốc sao lưu là của riêng từng tài khoản;
  /// giao diện và giờ nhắc là của cả máy.
  static const List<String> _ownKeys = [
    _kDailyGoal,
    _kDisplayName,
    _kAvatarPath,
    _kLastBackup,
  ];

  /// Tài khoản đang đăng nhập, null nếu chưa đăng nhập.
  String? account;

  String _own(String key) => _ownKey(key, account);

  static String _ownKey(String key, String? uid) => uid == null ? key : '$key@$uid';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Chuyển hồ sơ dùng chung của bản cũ sang tài khoản [uid].
  Future<void> adoptSharedProfile(SharedPreferences prefs, String uid) async {
    for (final key in _ownKeys) {
      final value = prefs.get(key);
      if (value is int) await prefs.setInt(_ownKey(key, uid), value);
      if (value is String) await prefs.setString(_ownKey(key, uid), value);
      await prefs.remove(key);
    }
  }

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
  Future<int> getDailyGoal() async => (await _prefs).getInt(_own(_kDailyGoal)) ?? 10;

  Future<void> setDailyGoal(int value) async =>
      (await _prefs).setInt(_own(_kDailyGoal), value);

  // ---- Hồ sơ
  Future<String> getDisplayName() async =>
      (await _prefs).getString(_own(_kDisplayName)) ?? '';

  Future<void> setDisplayName(String value) async =>
      (await _prefs).setString(_own(_kDisplayName), value);

  Future<String?> getAvatarPath() async =>
      (await _prefs).getString(_own(_kAvatarPath));

  Future<void> setAvatarPath(String? value) async {
    final p = await _prefs;
    if (value == null) {
      await p.remove(_own(_kAvatarPath));
    } else {
      await p.setString(_own(_kAvatarPath), value);
    }
  }

  // ---- Sao lưu
  Future<DateTime?> getLastBackup() async {
    final ms = (await _prefs).getInt(_own(_kLastBackup));
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastBackup(DateTime value) async =>
      (await _prefs).setInt(_own(_kLastBackup), value.millisecondsSinceEpoch);

  /// Mã của bản sao lưu mà dữ liệu trên máy đang khớp (vừa đẩy lên hoặc vừa khôi phục).
  Future<String?> getBackupId() async => (await _prefs).getString(_own(_kBackupId));

  Future<void> setBackupId(String value) async =>
      (await _prefs).setString(_own(_kBackupId), value);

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
