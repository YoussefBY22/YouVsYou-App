/// Pure helpers for the training feature (no Flutter imports).
library;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';

const prUnits = ['reps', 'kg', 's', 'km', 'min'];

bool lowerIsBetterFor(String unit) => unit == 's' || unit == 'min';

String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// "1:32" for seconds >= 60, "45 s", "24.5 min", "12 reps".
String fmtPrValue(double v, String unit) {
  if (unit == 's') {
    final s = v.round();
    if (s >= 60) return '${s ~/ 60}:${two(s % 60)}';
    return '${_num(v)} s';
  }
  if (unit == 'min') {
    final m = v.floor();
    final s = ((v - m) * 60).round();
    if (s == 0) return '$m min';
    return '$m:${two(s)} min';
  }
  return '${_num(v)} $unit';
}

/// Parses "12", "12.5", "1:30" (m:ss → seconds for unit s, minutes for unit min).
double? parsePrValue(String raw, String unit) {
  final s = raw.trim().replaceAll(',', '.');
  if (s.isEmpty) return null;
  if (s.contains(':')) {
    final p = s.split(':');
    final a = double.tryParse(p[0]), b = double.tryParse(p.length > 1 ? p[1] : '0');
    if (a == null || b == null) return null;
    return unit == 's' ? a * 60 + b : a + b / 60;
  }
  return double.tryParse(s);
}

/// Improvement of the best value over the first logged one, in percent (>= 0).
double prImprovementPct(List<PersonalRecord> history) {
  if (history.length < 2) return 0;
  final h = [...history]..sort((a, b) => a.date.compareTo(b.date));
  final first = h.first.value;
  if (first == 0) return 0;
  final lower = h.first.lowerIsBetter;
  final best = h.map((e) => e.value).reduce((a, b) => lower ? (a < b ? a : b) : (a > b ? a : b));
  final d = lower ? (first - best) / first : (best - first) / first;
  return d * 100;
}

/// History of an exercise (case-insensitive), oldest first.
List<PersonalRecord> prHistory(List<PersonalRecord> all, String exercise) {
  final k = exercise.trim().toLowerCase();
  final out = all.where((p) => p.exercise.trim().toLowerCase() == k).toList();
  out.sort((a, b) => a.date.compareTo(b.date));
  return out;
}

/// Distinct previous exercise names, most recent first.
List<String> exerciseSuggestions(List<PersonalRecord> all) {
  final sorted = [...all]..sort((a, b) => b.date.compareTo(a.date));
  final seen = <String>{};
  final out = <String>[];
  for (final p in sorted) {
    final k = p.exercise.trim().toLowerCase();
    if (k.isEmpty || !seen.add(k)) continue;
    out.add(p.exercise.trim());
  }
  return out;
}

List<WorkoutSession> finished(List<WorkoutSession> s) => s.where((w) => !w.isLive).toList();

List<WorkoutSession> sessionsBetween(List<WorkoutSession> s, DateTime from, DateTime toExclusive) =>
    finished(s).where((w) => !w.start.isBefore(from) && w.start.isBefore(toExclusive)).toList();

class WeekSummary {
  final int sessions;
  final Duration total;
  final int restSec;
  const WeekSummary(this.sessions, this.total, this.restSec);
  int get activeSec => (total.inSeconds - restSec).clamp(0, 1 << 30);
}

WeekSummary weekSummary(List<WorkoutSession> all, DateTime weekStart) {
  final list = sessionsBetween(all, weekStart, weekStart.add(const Duration(days: 7)));
  var total = Duration.zero;
  var rest = 0;
  for (final w in list) {
    total += w.duration;
    rest += w.restSec;
  }
  return WeekSummary(list.length, total, rest);
}

/// Training hours for the last [weeks] weeks (oldest → newest, current week last).
List<double> weeklyHours(List<WorkoutSession> all, int weeks) {
  final cur = startOfWeek(today());
  return [
    for (var i = weeks - 1; i >= 0; i--) weekSummary(all, cur.subtract(Duration(days: 7 * i))).total.inMinutes / 60,
  ];
}

/// Column-major heat cells (rows = Mon..Sun) for the last [weeks] weeks; future days = null.
List<double?> activityCells(List<WorkoutSession> all, int weeks) {
  final cur = startOfWeek(today());
  final start = cur.subtract(Duration(days: 7 * (weeks - 1)));
  final minutes = <String, int>{};
  for (final w in finished(all)) {
    final k = dayKey(w.start);
    minutes[k] = (minutes[k] ?? 0) + w.duration.inMinutes;
  }
  final out = <double?>[];
  for (var i = 0; i < weeks * 7; i++) {
    final d = DateTime(start.year, start.month, start.day + i);
    if (d.isAfter(today())) {
      out.add(null);
    } else {
      out.add(((minutes[dayKey(d)] ?? 0) / 90).clamp(0.0, 1.0));
    }
  }
  return out;
}

/// Total minutes per workout type id over the last [days] days.
Map<String, int> minutesByType(List<WorkoutSession> all, int days) {
  final from = today().subtract(Duration(days: days));
  final out = <String, int>{};
  for (final w in finished(all)) {
    if (w.start.isBefore(from)) continue;
    out[w.typeId] = (out[w.typeId] ?? 0) + w.duration.inMinutes;
  }
  return out;
}

/// Average rest in seconds over the last [days] days (0 when none).
double avgRestSec(List<WorkoutSession> all, {int days = 30}) {
  final from = today().subtract(Duration(days: days));
  var n = 0, sum = 0;
  for (final w in finished(all)) {
    if (w.start.isBefore(from)) continue;
    for (final r in w.rests) {
      n++;
      sum += r;
    }
  }
  return n == 0 ? 0 : sum / n;
}

String fmtClockSec(int s) => '${two(s ~/ 60)}:${two(s % 60)}';

/// "1h 20m" or "45m"
String fmtHm(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  return h > 0 ? '${h}h ${two(m)}m' : '${m}m';
}
