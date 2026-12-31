enum StatsPeriod { day, week, month }

class ChartBucket {
  const ChartBucket(this.label, this.value);

  final String label;
  final int value;
}

/// Các hàm thuần (dễ test) để tính streak và gom số liệu theo ngày/tuần/tháng.
class StatsCalculator {
  StatsCalculator._();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Số ngày học liên tiếp. Nếu hôm nay chưa học thì vẫn tính chuỗi đến hôm qua.
  static int streak(Set<DateTime> studiedDays, DateTime today) {
    var cursor = dateOnly(today);
    if (!studiedDays.contains(cursor)) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var count = 0;
    while (studiedDays.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  static const List<String> _monthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static List<ChartBucket> buckets(
    Map<DateTime, int> daily,
    StatsPeriod period,
    DateTime today, {
    bool english = false,
  }) {
    final t = dateOnly(today);
    switch (period) {
      case StatsPeriod.day:
        final names = english
            ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
            : const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
        return [
          for (var i = 6; i >= 0; i--)
            () {
              final d = DateTime(t.year, t.month, t.day - i);
              return ChartBucket(names[d.weekday - 1], daily[d] ?? 0);
            }(),
        ];
      case StatsPeriod.week:
        final monday = DateTime(t.year, t.month, t.day - (t.weekday - 1));
        return [
          for (var w = 7; w >= 0; w--)
            () {
              final start = DateTime(monday.year, monday.month, monday.day - 7 * w);
              var sum = 0;
              for (var k = 0; k < 7; k++) {
                sum += daily[DateTime(start.year, start.month, start.day + k)] ?? 0;
              }
              final label =
                  '${start.day.toString().padLeft(2, '0')}/${start.month.toString().padLeft(2, '0')}';
              return ChartBucket(label, sum);
            }(),
        ];
      case StatsPeriod.month:
        return [
          for (var m = 5; m >= 0; m--)
            () {
              final first = DateTime(t.year, t.month - m, 1);
              var sum = 0;
              daily.forEach((day, count) {
                if (day.year == first.year && day.month == first.month) {
                  sum += count;
                }
              });
              return ChartBucket(english ? _monthsEn[first.month - 1] : 'T${first.month}', sum);
            }(),
        ];
    }
  }
}
