/// Pure computations shared by dashboards (no Flutter imports → unit-testable).
library;

import '../core/utils/dates.dart';
import '../data/models/models.dart';

// ───────────────────────────── Habits ─────────────────────────────

/// Consecutive due-days completed, ending today (today counts only if done).
int habitStreak(Habit h, {DateTime? now}) {
  var d = dateOnly(now ?? DateTime.now());
  if (h.isDueOn(d) && !h.doneOn(d)) d = d.subtract(const Duration(days: 1));
  var streak = 0;
  for (var i = 0; i < 730; i++) {
    if (d.isBefore(dateOnly(h.createdAt))) break;
    if (h.isDueOn(d)) {
      if (h.doneOn(d)) {
        streak++;
      } else {
        break;
      }
    }
    d = d.subtract(const Duration(days: 1));
  }
  return streak;
}

int habitBestStreak(Habit h) {
  if (h.log.isEmpty) return 0;
  var best = 0, cur = 0;
  final start = dateOnly(h.createdAt);
  for (final d in daysBetween(start, today())) {
    if (!h.isDueOn(d)) continue;
    if (h.doneOn(d)) {
      cur++;
      if (cur > best) best = cur;
    } else if (!sameDay(d, today())) {
      cur = 0;
    }
  }
  return best;
}

/// Completion ratio of due days in [from]..[to].
double habitRate(Habit h, DateTime from, DateTime to) {
  var due = 0, done = 0;
  for (final d in daysBetween(from, to)) {
    if (!h.isDueOn(d)) continue;
    due++;
    if (h.doneOn(d)) done++;
  }
  return due == 0 ? 0 : done / due;
}

/// (done, due) habits on [day].
(int, int) habitsDay(List<Habit> habits, DateTime day) {
  var due = 0, done = 0;
  for (final h in habits.where((h) => !h.archived)) {
    if (!h.isDueOn(day)) continue;
    due++;
    if (h.doneOn(day)) done++;
  }
  return (done, due);
}

/// "Perfect day" streak: every due habit done.
int perfectDayStreak(List<Habit> habits) {
  var d = today();
  final (td, tt) = habitsDay(habits, d);
  if (tt > 0 && td < tt) d = d.subtract(const Duration(days: 1));
  var s = 0;
  for (var i = 0; i < 365; i++) {
    final (dn, du) = habitsDay(habits, d);
    if (du == 0) {
      d = d.subtract(const Duration(days: 1));
      continue;
    }
    if (dn < du) break;
    s++;
    d = d.subtract(const Duration(days: 1));
  }
  return s;
}

// ───────────────────────────── Tasks ─────────────────────────────

/// Tasks relevant to [day]: scheduled that day, recurring occurrences, and overdue (for today).
List<Task> tasksForDay(List<Task> tasks, DateTime day) {
  final isToday = sameDay(day, today());
  final out = tasks.where((t) {
    if (t.isRecurring) return t.occursOn(day);
    if (t.due == null) return false;
    if (sameDay(t.due!, day)) return true;
    return isToday && t.isOverdue;
  }).toList();
  out.sort((a, b) {
    final ad = a.isDoneOn(day) ? 1 : 0, bd = b.isDoneOn(day) ? 1 : 0;
    if (ad != bd) return ad - bd;
    if (a.priority != b.priority) return b.priority - a.priority;
    final at = a.hasTime ? a.due!.millisecondsSinceEpoch : 1 << 50;
    final bt = b.hasTime ? b.due!.millisecondsSinceEpoch : 1 << 50;
    return at.compareTo(bt);
  });
  return out;
}

/// Progress of a project 0..1 (manual override, else done/total tasks, else milestones).
double projectProgress(Project p, List<Task> tasks) {
  if (p.manualProgress != null) return p.manualProgress!.clamp(0, 1).toDouble();
  if (p.status == ProjectStatus.done) return 1;
  final pt = tasks.where((t) => t.projectId == p.id && !t.isRecurring).toList();
  if (pt.isNotEmpty) return pt.where((t) => t.isDone).length / pt.length;
  if (p.milestones.isNotEmpty) return p.milestones.where((m) => m.done).length / p.milestones.length;
  return 0;
}

// ───────────────────────────── Budget ─────────────────────────────

/// Budget period containing [d] given the salary day (monthStartDay).
(DateTime, DateTime) budgetPeriod(DateTime d, int startDay) {
  final sd = startDay.clamp(1, 28);
  final start = d.day >= sd ? DateTime(d.year, d.month, sd) : DateTime(d.year, d.month - 1, sd);
  final end = DateTime(start.year, start.month + 1, sd).subtract(const Duration(days: 1));
  return (start, end);
}

double sumTxns(Iterable<Txn> txns, TxnType type, DateTime from, DateTime to, {String? categoryId}) {
  final a = dateOnly(from), b = dateOnly(to);
  var s = 0.0;
  for (final t in txns) {
    if (t.type != type) continue;
    if (categoryId != null && t.categoryId != categoryId) continue;
    final d = dateOnly(t.date);
    if (d.isBefore(a) || d.isAfter(b)) continue;
    s += t.amount;
  }
  return s;
}

Map<String, double> spendByCategory(Iterable<Txn> txns, DateTime from, DateTime to) {
  final out = <String, double>{};
  final a = dateOnly(from), b = dateOnly(to);
  for (final t in txns) {
    if (t.type != TxnType.expense) continue;
    final d = dateOnly(t.date);
    if (d.isBefore(a) || d.isAfter(b)) continue;
    out[t.categoryId] = (out[t.categoryId] ?? 0) + t.amount;
  }
  return out;
}

/// Daily expense totals for each day in range.
List<double> dailySpend(Iterable<Txn> txns, DateTime from, DateTime to) {
  final days = daysBetween(from, to).toList();
  final idx = {for (var i = 0; i < days.length; i++) dayKey(days[i]): i};
  final out = List<double>.filled(days.length, 0);
  for (final t in txns) {
    if (t.type != TxnType.expense) continue;
    final i = idx[dayKey(t.date)];
    if (i != null) out[i] += t.amount;
  }
  return out;
}

double savedFor(Iterable<Txn> txns, String savingsId) =>
    txns.where((t) => t.savingsId == savingsId && (t.type == TxnType.saving || t.type == TxnType.investment)).fold(0.0, (s, t) => s + t.amount);

/// Recurring rules due between lastPosted (exclusive) and [now] (inclusive).
List<(RecurringRule, DateTime)> dueRecurring(List<RecurringRule> rules, DateTime now) {
  final out = <(RecurringRule, DateTime)>[];
  for (final r in rules.where((r) => r.active)) {
    final last = r.lastPosted == null ? null : parseDayKey(r.lastPosted!);
    // never posted → only post the occurrence of the current period if already passed
    var cursor = last == null ? dateOnly(now).subtract(const Duration(days: 31)) : last.add(const Duration(days: 1));
    if (last == null) {
      // start from the latest occurrence ≤ now only
      DateTime? latest;
      for (final d in daysBetween(cursor, now)) {
        if (isOccurrence(r, d)) latest = d;
      }
      if (latest != null) out.add((r, latest));
      continue;
    }
    for (final d in daysBetween(cursor, now)) {
      if (isOccurrence(r, d)) out.add((r, d));
    }
  }
  return out;
}

/// How many times a rule happens between [from] and [to] (both included).
int occurrencesIn(RecurringRule r, DateTime from, DateTime to) => daysBetween(from, to).where((d) => isOccurrence(r, d)).length;

bool isOccurrence(RecurringRule r, DateTime d) =>
    r.period == Period.weekly ? d.weekday == r.day : d.day == r.day.clamp(1, 28);

// ──────────────────────────── Training ────────────────────────────

/// Best value per exercise, honoring lowerIsBetter.
Map<String, PersonalRecord> bestRecords(List<PersonalRecord> prs) {
  final out = <String, PersonalRecord>{};
  for (final p in prs) {
    final k = p.exercise.trim().toLowerCase();
    final cur = out[k];
    if (cur == null || (p.lowerIsBetter ? p.value < cur.value : p.value > cur.value)) out[k] = p;
  }
  return out;
}

/// Consecutive weeks (Mon-Sun) with ≥ [minPerWeek] workouts, ending this week.
int trainingWeekStreak(List<WorkoutSession> s, {int minPerWeek = 2}) {
  var w = startOfWeek(today());
  var streak = 0;
  for (var i = 0; i < 104; i++) {
    final end = w.add(const Duration(days: 7));
    final n = s.where((x) => !x.start.isBefore(w) && x.start.isBefore(end)).length;
    if (n >= minPerWeek) {
      streak++;
    } else if (i > 0) {
      break;
    }
    w = w.subtract(const Duration(days: 7));
  }
  return streak;
}

// ───────────────────────────── Sleep ─────────────────────────────

double avgSleepMin(List<SleepLog> logs, int days) {
  final from = today().subtract(Duration(days: days));
  final rec = logs.where((l) => !l.isOpen && l.nightOf.isAfter(from)).toList();
  if (rec.isEmpty) return 0;
  return rec.fold<double>(0, (s, l) => s + l.duration.inMinutes) / rec.length;
}

// ───────────────────────────── XP / Level ─────────────────────────────

class XpBreakdown {
  final int total;
  final int level;
  final int intoLevel;
  final int levelSize;
  const XpBreakdown(this.total, this.level, this.intoLevel, this.levelSize);
  double get progress => levelSize == 0 ? 0 : intoLevel / levelSize;
}

/// XP: habit check 10, task done 15 (+10 high priority), prayer on time 20 / late 8,
/// workout 40, sleep within target 15. Level n needs 500 * n XP.
XpBreakdown computeXp({
  required List<Habit> habits,
  required List<Task> tasks,
  required List<PrayerDay> prayers,
  required List<WorkoutSession> workouts,
  required List<SleepLog> sleep,
  int sleepTargetMin = 450,
  int bonus = 0,
}) {
  var xp = bonus;
  for (final h in habits) {
    for (final v in h.log.values) {
      xp += (v >= h.target ? 10 : 0);
    }
  }
  for (final t in tasks) {
    if (t.isRecurring) {
      xp += t.doneDays.length * 10;
    } else if (t.isDone) {
      xp += 15 + (t.priority >= 2 ? 10 : 0);
    }
  }
  for (final p in prayers) {
    for (final s in Salah.values) {
      final m = p.mark(s);
      if (m == PrayerMark.onTime || m == PrayerMark.jamaah) xp += m == PrayerMark.jamaah ? 25 : 20;
      if (m == PrayerMark.late || m == PrayerMark.qada) xp += 8;
    }
  }
  xp += workouts.where((w) => !w.isLive).length * 40;
  xp += sleep.where((l) => !l.isOpen && (l.duration.inMinutes - sleepTargetMin).abs() <= 45).length * 15;

  var level = 1, remaining = xp;
  while (remaining >= 500 * level) {
    remaining -= 500 * level;
    level++;
  }
  return XpBreakdown(xp, level, remaining, 500 * level);
}
