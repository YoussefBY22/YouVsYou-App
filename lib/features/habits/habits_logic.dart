/// Pure helpers for the habits feature (no Flutter imports).
library;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';

enum CellState { done, partial, missed, notDue, future }

CellState habitCellState(Habit h, DateTime d) {
  final day = dateOnly(d);
  final isFuture = day.isAfter(today());
  final n = h.countOn(day);
  if (n >= h.target) return CellState.done;
  if (isFuture) return h.isDueOn(day) ? CellState.future : CellState.notDue;
  if (n > 0) return CellState.partial;
  return h.isDueOn(day) ? CellState.missed : CellState.notDue;
}

class MonthStats {
  final int goal, actual;
  const MonthStats(this.goal, this.actual);
  int get left => (goal - actual).clamp(0, 1 << 20);
  double get progress => goal == 0 ? 0 : (actual / goal).clamp(0.0, 1.0);
}

MonthStats habitMonthStats(Habit h, DateTime month) {
  var goal = 0, actual = 0;
  for (var i = 1; i <= daysInMonth(month); i++) {
    final d = DateTime(month.year, month.month, i);
    if (h.isDueOn(d)) goal++;
    if (h.isDueOn(d) && h.doneOn(d)) actual++;
  }
  return MonthStats(goal, actual);
}

/// Last [n] days ending today, oldest first.
List<DateTime> lastDays(int n) {
  final t0 = today();
  return [for (var i = n - 1; i >= 0; i--) DateTime(t0.year, t0.month, t0.day - i)];
}

/// Column-major heat cells (7 rows Mon..Sun) of the last [weeks] weeks.
List<double?> habitHeatCells(Habit h, int weeks) {
  final start = startOfWeek(today()).subtract(Duration(days: 7 * (weeks - 1)));
  final out = <double?>[];
  for (var i = 0; i < weeks * 7; i++) {
    final d = DateTime(start.year, start.month, start.day + i);
    if (d.isAfter(today())) {
      out.add(null);
      continue;
    }
    if (!h.isDueOn(d) && h.countOn(d) == 0) {
      out.add(null);
      continue;
    }
    out.add((h.countOn(d) / h.target).clamp(0.0, 1.0));
  }
  return out;
}

/// Habits ordered for display (non archived).
List<Habit> activeHabits(List<Habit> all) {
  final l = all.where((h) => !h.archived).toList();
  l.sort((a, b) => a.order.compareTo(b.order));
  return l;
}

String fmtReminder(String? r) => r ?? '';
