import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/constants/app_constants.dart';
import '../../core/utils/stats_calculator.dart';
import '../../core/utils/streak.dart';
import '../repositories/settings_repository.dart';
import '../repositories/study_repository.dart';

abstract class ReminderService {
  Future<void> init();

  /// Xin quyền hiện thông báo (Android 13+). Trả về true nếu được cấp.
  Future<bool> requestPermission();

  /// Hủy và lên lịch lại các nhắc nhở theo cài đặt + số từ đến hạn hiện tại.
  Future<void> reschedule();

  /// Báo ngay chuỗi [days] ngày học liên tiếp (khi vừa học xong bài đầu tiên trong ngày).
  /// Chỉ hiện nếu người dùng bật "Nhắc giữ chuỗi ngày học".
  Future<void> notifyStreak(int days);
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
  static const int _idLost = 3000;
  static const int _idNow = 4000;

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
          android: AndroidInitializationSettings('@drawable/ic_stat_book'),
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
      final tr = await _translator();

      final now = DateTime.now();
      final studiedToday = await _study.countStudiedOn(now) > 0;
      final daily = await _study.dailyWordCounts(since: AppConstants.historyStart);
      final streak = StatsCalculator.streak(daily.keys.toSet(), now);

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
                tr('Đến giờ ôn từ vựng', 'Time to review'),
                tr('Bạn có $due từ cần ôn. Học ngay để không bị quên nhé!',
                    'Words waiting for review: $due. Study now so you do not forget them!'),
              );
            } else if (cfg.dailyEnabled) {
              await _schedule(
                _idDaily + i,
                at,
                tr('Đến giờ học từ vựng', 'Time to learn'),
                tr('Dành vài phút để học từ mới nào!', 'Take a few minutes to learn new words!'),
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
              i == 0 && streak > 0
                  ? tr('Chuỗi $streak ngày sắp mất', 'Your $streak-day streak is about to end')
                  : tr('Giữ chuỗi ngày học', 'Keep your streak'),
              i == 0 && streak > 0
                  ? tr('Bạn chưa học hôm nay. Học ngay vài phút để giữ chuỗi $streak ngày liên tiếp!',
                      'You have not studied today. A few minutes will keep your $streak-day streak!')
                  : tr('Chỉ cần vài phút hôm nay để giữ chuỗi ngày học liên tiếp!',
                      'A few minutes today will keep your streak going!'),
            );
          }
        }
      }

      // Hôm nay không học thì sáng mai báo mất chuỗi. Học xong sẽ lên lịch lại nên thông báo này bị hủy.
      if (cfg.streakEnabled && streak > 0 && !studiedToday) {
        final lostAt = DateTime(now.year, now.month, now.day + 1, 8);
        await _schedule(
          _idLost,
          lostAt,
          tr('Bạn đã mất chuỗi $streak ngày', 'You lost your $streak-day streak'),
          tr('Đừng buồn, bắt đầu một chuỗi mới ngay hôm nay nhé!',
              'No worries, start a new one today!'),
        );
      }
    } catch (_) {
      // Lỗi thông báo không được làm hỏng ứng dụng.
    }
  }

  @override
  Future<void> notifyStreak(int days) async {
    if (!_ready || days <= 0) return;
    try {
      final cfg = await _settings.getReminderConfig();
      if (!cfg.streakEnabled) return;
      final tr = await _translator();
      await _plugin.show(
        _idNow,
        tr('Chuỗi $days ngày liên tiếp', '$days-day streak'),
        Streak.isMilestone(days)
            ? tr('Mốc $days ngày học liên tiếp! Bạn thật kiên trì, hãy giữ vững nhé.',
                '$days days in a row! Great work, keep it up.')
            : tr('Bạn đã học $days ngày liên tiếp. Mai nhớ học tiếp, bỏ lỡ một ngày là mất chuỗi.',
                'Study again tomorrow: missing a day ends the streak.'),
        _details,
      );
    } catch (_) {}
  }

  /// Thông báo hiện ngoài app nên không có BuildContext, phải đọc ngôn ngữ đã lưu.
  Future<String Function(String vi, String en)> _translator() async {
    final english = await _settings.getLanguage() == 'en';
    return (String vi, String en) => english ? en : vi;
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
