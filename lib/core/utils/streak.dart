/// Chuỗi ngày học liên tiếp: mốc chúc mừng và nội dung thông báo.
class Streak {
  Streak._();

  /// Các mốc được chúc mừng (số ngày liên tiếp).
  static const List<int> milestones = [3, 7, 14, 30, 50, 100, 200, 365];

  static bool isMilestone(int days) => milestones.contains(days);

  /// Mốc tiếp theo cần đạt, null nếu đã qua mốc cuối.
  static int? nextMilestone(int days) {
    for (final m in milestones) {
      if (m > days) return m;
    }
    return null;
  }

  /// Dòng ngắn cho banner ở màn Bộ từ.
  static String bannerText(int days, {required bool studiedToday, bool en = false}) {
    if (en) {
      if (days <= 0) return 'Study one lesson today to start your streak.';
      if (studiedToday) return '$days-day streak. You have studied today.';
      return '$days-day streak. Study today to keep it; miss a day and it resets.';
    }
    if (days <= 0) return 'Học một bài hôm nay để bắt đầu chuỗi ngày học.';
    if (studiedToday) return 'Chuỗi $days ngày liên tiếp. Hôm nay bạn đã học rồi.';
    return 'Chuỗi $days ngày. Học hôm nay để giữ chuỗi, bỏ lỡ là mất chuỗi.';
  }

  /// Nội dung hộp chúc mừng sau khi học xong một bài.
  static String celebration(int days, {required bool extendedToday, bool en = false}) {
    if (en) {
      if (days <= 0) return 'Study every day to build a streak.';
      if (isMilestone(days)) return '$days days in a row! Fantastic, keep it up.';
      if (extendedToday) return 'Your streak grew to $days days in a row.';
      return 'Current streak: $days days in a row.';
    }
    if (days <= 0) return 'Hãy học đều mỗi ngày để tạo chuỗi.';
    if (isMilestone(days)) return 'Mốc $days ngày liên tiếp! Tuyệt vời, hãy giữ vững nhé.';
    if (extendedToday) return 'Chuỗi tăng lên $days ngày liên tiếp.';
    return 'Chuỗi hiện tại: $days ngày liên tiếp.';
  }
}
