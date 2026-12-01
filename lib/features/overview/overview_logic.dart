/// Pure helpers for the overview dashboards (no widgets).
library;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';
import '../../logic/stats.dart';

/// Life score 0..100 for [day]: average of habits completion %, prayers prayed %
/// and tasks completed % (components with nothing due are skipped).
double lifeScore(
  DateTime day, {
  required List<Habit> habits,
  required List<Task> tasks,
  required PrayerDay Function(DateTime) prayerDay,
}) {
  final parts = <double>[];
  final (hd, hu) = habitsDay(habits, day);
  if (hu > 0) parts.add(hd / hu);
  parts.add(prayerDay(day).prayedCount / 5);
  final dayTasks = tasksForDay(tasks, day);
  if (dayTasks.isNotEmpty) parts.add(dayTasks.where((t) => t.isDoneOn(day)).length / dayTasks.length);
  return parts.fold<double>(0, (a, b) => a + b) / parts.length * 100;
}

class LifePulse {
  final List<double> values;
  final List<String> labels;
  final double avg;
  final double delta; // vs previous equivalent range
  const LifePulse(this.values, this.labels, this.avg, this.delta);
}

/// range: 0 = 7 days, 1 = 4 weeks, 2 = 6 months.
LifePulse computeLifePulse(
  int range, {
  required String lang,
  required List<Habit> habits,
  required List<Task> tasks,
  required PrayerDay Function(DateTime) prayerDay,
}) {
  double score(DateTime d) => lifeScore(d, habits: habits, tasks: tasks, prayerDay: prayerDay);
  double avgOf(DateTime from, DateTime to) {
    final days = daysBetween(from, to).toList();
    if (days.isEmpty) return 0;
    return days.fold<double>(0, (a, d) => a + score(d)) / days.length;
  }

  final now = today();
  final values = <double>[];
  final labels = <String>[];
  double prev;
  switch (range) {
    case 0:
      for (var i = 6; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        values.add(score(d));
        labels.add(weekdayName(d.weekday, lang, short: true));
      }
      prev = avgOf(now.subtract(const Duration(days: 13)), now.subtract(const Duration(days: 7)));
      break;
    case 1:
      for (var i = 3; i >= 0; i--) {
        final end = now.subtract(Duration(days: 7 * i));
        values.add(avgOf(end.subtract(const Duration(days: 6)), end));
        labels.add(shortDate(end, lang));
      }
      prev = avgOf(now.subtract(const Duration(days: 55)), now.subtract(const Duration(days: 28)));
      break;
    default:
      for (var i = 5; i >= 0; i--) {
        final m = DateTime(now.year, now.month - i, 1);
        final end = i == 0 ? now : endOfMonth(m);
        values.add(avgOf(m, end));
        labels.add(monthName(m.month, lang, short: true));
      }
      final pm = DateTime(now.year, now.month - 6, 1);
      prev = avgOf(pm, endOfMonth(DateTime(now.year, now.month - 6, 1)));
  }
  final avg = values.isEmpty ? 0.0 : values.reduce((a, b) => a + b) / values.length;
  return LifePulse(values, labels, avg, avg - prev);
}

/// (done, partial, remaining) habits today.
(int, int, int) habitsTodaySplit(List<Habit> habits) {
  final d = today();
  var done = 0, partial = 0, rest = 0;
  for (final h in habits.where((h) => !h.archived && h.isDueOn(d))) {
    if (h.doneOn(d)) {
      done++;
    } else if (h.countOn(d) > 0) {
      partial++;
    } else {
      rest++;
    }
  }
  return (done, partial, rest);
}

/// Prayers this week so far: (onTime, late, missed/unmarked-past).
(int, int, int) prayerWeek(PrayerDay Function(DateTime) prayerDay, {DateTime? now}) {
  final n = now ?? DateTime.now();
  var onTime = 0, late = 0, missed = 0;
  for (final d in daysBetween(startOfWeek(n), dateOnly(n))) {
    final p = prayerDay(d);
    for (final s in Salah.values) {
      final m = p.mark(s);
      if (m == PrayerMark.onTime || m == PrayerMark.jamaah) {
        onTime++;
      } else if (m == PrayerMark.late || m == PrayerMark.qada) {
        late++;
      } else if (m == PrayerMark.missed) {
        missed++;
      }
    }
  }
  return (onTime, late, missed);
}

/// Finished workouts this week.
List<WorkoutSession> workoutsThisWeek(List<WorkoutSession> all) {
  final from = startOfWeek(today());
  return all.where((w) => !w.isLive && !w.start.isBefore(from)).toList();
}

/// Training minutes for each day Mon..Sun of this week.
List<double> trainingMinutesWeek(List<WorkoutSession> all) {
  final from = startOfWeek(today());
  final out = List<double>.filled(7, 0);
  for (final w in all.where((w) => !w.isLive)) {
    final i = dateOnly(w.start).difference(from).inDays;
    if (i >= 0 && i < 7) out[i] += w.activeTime.inMinutes.toDouble().clamp(0, 600);
  }
  return out;
}

/// Last completed sleep log (most recent wake).
SleepLog? lastSleep(List<SleepLog> logs) {
  SleepLog? best;
  for (final l in logs.where((l) => !l.isOpen)) {
    if (best == null || l.wake!.isAfter(best.wake!)) best = l;
  }
  return best;
}

/// Task counts by status for the board: (todo, doing, review, done).
List<int> taskStatusCounts(List<Task> tasks) {
  final c = [0, 0, 0, 0];
  for (final t in tasks) {
    if (t.isRecurring) continue;
    c[t.status.index]++;
  }
  return c;
}

/// Minutes of tasks+events in work vs life area this week: (work, life).
(double, double) balanceWeek(List<Task> tasks, List<CalEvent> events) {
  final from = startOfWeek(today());
  final to = from.add(const Duration(days: 6));
  var work = 0.0, life = 0.0;
  void add(Area a, double m) => a == Area.work ? work += m : life += m;
  for (final d in daysBetween(from, to)) {
    for (final t in tasks) {
      final on = t.isRecurring ? t.occursOn(d) : (t.due != null && sameDay(t.due!, d));
      if (on) add(t.area, t.estimateMin > 0 ? t.estimateMin.toDouble() : 30);
    }
    for (final e in events.where((e) => e.occursOn(d))) {
      final (s, en) = e.occurrence(d);
      add(e.area, e.allDay ? 60 : en.difference(s).inMinutes.toDouble().clamp(0, 600));
    }
  }
  return (work, life);
}
