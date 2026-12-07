import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../repositories/settings_repository.dart';
import '../repositories/study_repository.dart';

abstract class ReminderService {
  Future<void> init();

  /// Xin quyền hiện thông báo (Android 13+). Trả về true nếu được cấp.
  Future<bool> requestPermission();

  /// Hủy và lên lịch lại các nhắc nhở theo cài đặt + số từ đến hạn hiện tại.
  Future<void> reschedule();
}

/// Local Notification: nhắc học hằng ngày, nhắc khi có từ đến hạn, nhắc giữ streak.
///
/// Lên lịch trước [_daysAhead] ngày bằng các thông báo một lần (đúng thời điểm
/// tuyệt đối), và lên lịch lại mỗi lần mở app / học xong / đổi cài đặt.
class LocalReminderService implements ReminderService {
  LocalReminderService(this._settings, this._study);

  static const int _daysAhead = 14;
  static const int _streakHour = 21;
  static const int _idDaily = 1000;
  static const int _idStreak = 2000;

  final SettingsRepository _settings;
  final StudyRepository _study;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminder',
      'Nhắc học từ vựng',
      channelDescription: 'Nhắc học, ôn từ đến hạn và giữ chuỗi ngày học',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> reschedule() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final cfg = await _settings.getReminderConfig();
      if (!cfg.anyEnabled) return;

      final now = DateTime.now();
      final studiedToday = await _study.countStudiedOn(now) > 0;

      for (var i = 0; i < _daysAhead; i++) {
        if (cfg.dailyEnabled || cfg.dueEnabled) {
          final at = DateTime(now.year, now.month, now.day + i, cfg.hour, cfg.minute);
          if (at.isAfter(now)) {
            final endOfDay = DateTime(now.year, now.month, now.day + i + 1)
                .subtract(const Duration(milliseconds: 1));
            final due = await _study.countDue(before: endOfDay);
            if (due > 0) {
              await _schedule(
                _idDaily + i,
                at,
                'Đến giờ ôn từ vựng',
                'Bạn có $due từ cần ôn. Học ngay để không bị quên nhé!',
              );
            } else if (cfg.dailyEnabled) {
              await _schedule(
                _idDaily + i,
                at,
                'Đến giờ học từ vựng',
                'Dành vài phút để học từ mới nào!',
              );
            }
          }
        }

        if (cfg.streakEnabled) {
          final at = DateTime(now.year, now.month, now.day + i, _streakHour);
          final skipToday = i == 0 && studiedToday;
          if (at.isAfter(now) && !skipToday) {
            await _schedule(
              _idStreak + i,
              at,
              'Giữ chuỗi ngày học',
              'Chỉ cần vài phút hôm nay để không mất streak!',
            );
          }
        }
      }
    } catch (_) {
      // Lỗi thông báo không được làm hỏng ứng dụng.
    }
  }

  Future<void> _schedule(int id, DateTime at, String title, String body) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(at, tz.UTC),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
