/// Pure scoring maths of the duel (no Flutter, no AppState → testable with plain dart).
library;

import '../../data/models/models.dart';

/// Everything measured about one day, as plain data.
class DayInputs {
  final DateTime day;
  final PrayerDay prayer;
  final DayLog log;
  final int? wakeMin; // from sleep log, minutes after midnight
  final double? sleepMin;
  final int habitsDone, habitsDue;
  final int tasksDone, tasksTotal;
  final int workouts;
  final double trainMin;
  final double spent;
  final double allowance; // daily allowance (0 = no budget)
  final bool trainingScheduled;

  const DayInputs({
    required this.day,
    required this.prayer,
    required this.log,
    this.wakeMin,
    this.sleepMin,
    this.habitsDone = 0,
    this.habitsDue = 0,
    this.tasksDone = 0,
    this.tasksTotal = 0,
    this.workouts = 0,
    this.trainMin = 0,
    this.spent = 0,
    this.allowance = 0,
    this.trainingScheduled = false,
  });
}

/// Built-in metric keys.
const builtInMetrics = [
  'prayers_on_time',
  'prayers_mosque',
  'wake_time',
  'sleep_min',
  'deep_work_min',
  'social_min',
  'habits_pct',
  'tasks_pct',
  'trained',
  'spend_vs_allowance',
];

bool isCustomMetric(String m) => m.startsWith('custom:');

/// Metrics the user types in by hand every day.
bool isManualMetric(String m) => m == 'deep_work_min' || m == 'social_min' || isCustomMetric(m);

/// Measured value of [metric] for the day, or null when there is no data.
double? metricValue(String metric, DayInputs d) {
  switch (metric) {
    case 'prayers_on_time':
      return d.prayer.marks.isEmpty ? null : d.prayer.onTimeCount.toDouble();
    case 'prayers_mosque':
      return d.prayer.marks.isEmpty ? null : d.prayer.mosqueCount.toDouble();
    case 'wake_time':
      return d.log.value('wake_time') ?? d.wakeMin?.toDouble();
    case 'sleep_min':
      return d.log.value('sleep_min') ?? d.sleepMin;
    case 'habits_pct':
      return d.habitsDue == 0 ? null : d.habitsDone / d.habitsDue * 100;
    case 'tasks_pct':
      return d.tasksTotal == 0 ? null : d.tasksDone / d.tasksTotal * 100;
    case 'trained':
      return d.workouts > 0 ? 1 : (d.trainingScheduled ? 0 : null);
    case 'spend_vs_allowance':
      return d.allowance <= 0 ? null : d.spent / d.allowance * 100;
    default:
      return d.log.value(metric); // deep_work_min, social_min, custom:*
  }
}

/// False when the standard does not apply that day (nothing due, rest day, no budget).
bool metricApplies(String metric, DayInputs d) {
  switch (metric) {
    case 'habits_pct':
      return d.habitsDue > 0;
    case 'tasks_pct':
      return d.tasksTotal > 0;
    case 'trained':
      return d.trainingScheduled || d.workouts > 0;
    case 'spend_vs_allowance':
      return d.allowance > 0;
    default:
      return true;
  }
}

/// 0..1 closeness of [actual] to the standard. Missing data = 0.
double standardScore(IdealStandard s, double? actual) {
  if (actual == null) return 0;
  final tg = s.target;
  if (s.metric == 'wake_time') {
    // on time = 1, loses everything after 3 h late
    final late = actual - tg;
    return late <= 0 ? 1 : (1 - late / 180).clamp(0.0, 1.0);
  }
  if (s.lowerIsBetter) {
    if (actual <= tg) return 1;
    if (tg <= 0) return 0;
    return (tg / actual).clamp(0.0, 1.0);
  }
  if (tg <= 0) return 1;
  return (actual / tg).clamp(0.0, 1.0);
}

class DuelRow {
  final IdealStandard standard;
  final double? actual;
  final double score; // 0..1
  final bool applies;
  const DuelRow(this.standard, this.actual, this.score, this.applies);
  bool get met => applies && score >= 0.999;
}

class DuelDay {
  final DateTime day;
  final List<DuelRow> rows;
  final double match; // 0..100
  const DuelDay(this.day, this.rows, this.match);
  List<DuelRow> get counted => rows.where((r) => r.applies).toList();
  int get metCount => rows.where((r) => r.met).length;
}

/// Compares a day against the enabled standards.
DuelDay duelFrom(Iterable<IdealStandard> standards, DayInputs d) {
  final rows = <DuelRow>[];
  for (final s in standards.where((s) => s.enabled && !s.metric.startsWith('config:'))) {
    final a = metricValue(s.metric, d);
    rows.add(DuelRow(s, a, standardScore(s, a), metricApplies(s.metric, d)));
  }
  final counted = rows.where((r) => r.applies).toList();
  final match = counted.isEmpty ? 0.0 : counted.fold<double>(0, (p, r) => p + r.score) / counted.length * 100;
  return DuelDay(d.day, rows, match);
}

/// Consecutive days (newest last) with match ≥ [threshold], ending at the last entry
/// (a final unfinished day that misses the threshold is skipped when [skipLast]).
int matchStreak(List<double> matches, {double threshold = 80, bool skipLast = true}) {
  var i = matches.length - 1;
  if (skipLast && i >= 0 && matches[i] < threshold) i--;
  var n = 0;
  for (; i >= 0; i--) {
    if (matches[i] >= threshold) {
      n++;
    } else {
      break;
    }
  }
  return n;
}
