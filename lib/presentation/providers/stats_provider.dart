import 'package:flutter/foundation.dart';

import '../../core/utils/stats_calculator.dart';
import '../../data/repositories/study_repository.dart';
import 'progress_tracker.dart';

class StatsProvider extends ChangeNotifier {
  StatsProvider({
    required StudyRepository repository,
    required ProgressTracker tracker,
    required int Function() dailyGoal,
    DateTime Function()? clock,
  })  : _repository = repository,
        _tracker = tracker,
        _dailyGoal = dailyGoal,
        _clock = clock ?? DateTime.now {
    _tracker.addListener(load);
  }

  final StudyRepository _repository;
  final ProgressTracker _tracker;
  final int Function() _dailyGoal;
  final DateTime Function() _clock;

  bool _disposed = false;
  bool _isLoading = true;
  String? _error;
  Map<DateTime, int> _daily = {};
  List<int> _mastery = [0, 0, 0];

  StatsPeriod period = StatsPeriod.day;
  bool lineChart = false;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// [chưa học, đang học, đã thuộc]
  List<int> get mastery => _mastery;
  int get totalWords => _mastery.fold(0, (a, b) => a + b);
  int get goal => _dailyGoal();

  int get todayCount => _daily[StatsCalculator.dateOnly(_clock())] ?? 0;

  double get goalProgress {
    final g = goal;
    if (g <= 0) return 0;
    final p = todayCount / g;
    return p > 1 ? 1 : p;
  }

  int get streak => StatsCalculator.streak(_daily.keys.toSet(), _clock());

  /// Ngày [day] có học ít nhất một từ.
  bool studiedOn(DateTime day) =>
      (_daily[StatsCalculator.dateOnly(day)] ?? 0) > 0;

  /// Hôm nay đã học ít nhất một từ (đã chấm mức nhớ).
  bool get studiedToday => todayCount > 0;

  List<ChartBucket> get buckets =>
      StatsCalculator.buckets(_daily, period, _clock());

  bool get hasAnyStudy => _daily.isNotEmpty;

  Future<void> load() async {
    try {
      final today = StatsCalculator.dateOnly(_clock());
      final since = DateTime(today.year, today.month, today.day - 200);
      _daily = await _repository.dailyWordCounts(since: since);
      _mastery = await _repository.masteryCounts();
      _error = null;
    } catch (_) {
      _error = 'Không tải được thống kê. Vui lòng thử lại.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  void setPeriod(StatsPeriod value) {
    period = value;
    _safeNotify();
  }

  void setLineChart(bool value) {
    lineChart = value;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _tracker.removeListener(load);
    super.dispose();
  }
}
