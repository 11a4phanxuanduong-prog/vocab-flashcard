/// Cấu hình nhắc học.
class ReminderConfig {
  const ReminderConfig({
    this.dailyEnabled = false,
    this.dueEnabled = false,
    this.streakEnabled = false,
    this.hour = 20,
    this.minute = 0,
  });

  final bool dailyEnabled;
  final bool dueEnabled;
  final bool streakEnabled;
  final int hour;
  final int minute;

  bool get anyEnabled => dailyEnabled || dueEnabled || streakEnabled;

  ReminderConfig copyWith({
    bool? dailyEnabled,
    bool? dueEnabled,
    bool? streakEnabled,
    int? hour,
    int? minute,
  }) {
    return ReminderConfig(
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      dueEnabled: dueEnabled ?? this.dueEnabled,
      streakEnabled: streakEnabled ?? this.streakEnabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}
