import 'package:flutter/foundation.dart';

import '../../data/models/reminder_config.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/reminder_service.dart';

/// Hồ sơ cá nhân, mục tiêu học mỗi ngày và cài đặt nhắc học.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._repository, this._reminders);

  static const int minGoal = 1;
  static const int maxGoal = 200;

  final SettingsRepository _repository;
  final ReminderService _reminders;

  int _dailyGoal = 10;
  ReminderConfig _reminderConfig = const ReminderConfig();
  String _displayName = '';
  String? _avatarPath;
  DateTime? _lastBackup;
  bool _isLoaded = false;

  int get dailyGoal => _dailyGoal;
  ReminderConfig get reminders => _reminderConfig;
  String get displayName => _displayName;
  String? get avatarPath => _avatarPath;
  DateTime? get lastBackup => _lastBackup;
  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    try {
      _dailyGoal = await _repository.getDailyGoal();
      _reminderConfig = await _repository.getReminderConfig();
      _displayName = await _repository.getDisplayName();
      _avatarPath = await _repository.getAvatarPath();
      _lastBackup = await _repository.getLastBackup();
    } catch (_) {
      // Dùng giá trị mặc định nếu đọc lỗi.
    }
    _isLoaded = true;
    notifyListeners();
    await _reminders.reschedule();
  }

  Future<void> setDailyGoal(int value) async {
    final v = value < minGoal ? minGoal : (value > maxGoal ? maxGoal : value);
    if (v == _dailyGoal) return;
    _dailyGoal = v;
    notifyListeners();
    await _repository.setDailyGoal(v);
  }

  /// Trả về false nếu người dùng từ chối quyền thông báo.
  Future<bool> updateReminders(ReminderConfig config) async {
    var granted = true;
    if (config.anyEnabled && !_reminderConfig.anyEnabled) {
      granted = await _reminders.requestPermission();
    }
    _reminderConfig = config;
    notifyListeners();
    await _repository.saveReminderConfig(config);
    await _reminders.reschedule();
    return granted;
  }

  Future<void> setDisplayName(String name) async {
    _displayName = name.trim();
    notifyListeners();
    await _repository.setDisplayName(_displayName);
  }

  Future<void> setAvatarPath(String? path) async {
    _avatarPath = path;
    notifyListeners();
    await _repository.setAvatarPath(path);
  }

  /// Mã bản sao lưu mà dữ liệu trên máy đang khớp, null nếu chưa sao lưu hay khôi phục.
  Future<String?> backupId() => _repository.getBackupId();

  Future<void> setBackupId(String value) => _repository.setBackupId(value);

  Future<void> setLastBackup(DateTime value) async {
    _lastBackup = value;
    notifyListeners();
    await _repository.setLastBackup(value);
  }
}
