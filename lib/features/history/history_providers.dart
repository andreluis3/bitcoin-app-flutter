import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/data_revision.dart';
import '../../data/models/anomaly_event.dart';
import '../../data/models/daily_summary.dart';
import '../../data/models/performance_stats.dart';
import '../../data/repositories/analysis_repository.dart';
import '../../data/repositories/anomaly_repository.dart';

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() => _today();

  void set(DateTime day) => state = DateTime(day.year, day.month, day.day);

  void shift(int days) {
    final next = DateTime(state.year, state.month, state.day + days);
    if (next.isAfter(_today())) return;
    state = next;
  }

  bool get isToday => state == _today();
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(
  SelectedDay.new,
);

final dailySummaryProvider = FutureProvider<DailySummary>((ref) async {
  ref.watch(dataRevisionProvider);
  final day = ref.watch(selectedDayProvider);
  return ref.watch(anomalyRepositoryProvider).dailySummary(day);
});

final dayEventsProvider = FutureProvider<List<AnomalyEvent>>((ref) async {
  ref.watch(dataRevisionProvider);
  final day = ref.watch(selectedDayProvider);
  return ref.watch(anomalyRepositoryProvider).listForDay(day);
});

final totalEventsProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(anomalyRepositoryProvider).count();
});

final performanceStatsProvider = FutureProvider<PerformanceStats>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(analysisRepositoryProvider).getStats();
});
