import 'dart:math' as math;

import '../../ui/kit/kit.dart';

/// Progress 0..1 of a goal: numeric target if set, otherwise the average of
/// linked projects, linked habits' 30-day rate and the linked savings goal.
double goalProgress(Goal g, AppState app) {
  if (g.done) return 1;
  if (g.target > 0) return (g.current / g.target).clamp(0.0, 1.0);
  final parts = goalProgressParts(g, app);
  if (parts.isEmpty) return 0;
  return parts.fold<double>(0, (a, b) => a + b) / parts.length;
}

/// Individual progress values of the linked items (each 0..1).
List<double> goalProgressParts(Goal g, AppState app) {
  final parts = <double>[];
  for (final id in g.projectIds) {
    final p = app.projects.byId(id);
    if (p != null) parts.add(projectProgress(p, app.tasks.all));
  }
  final to = today(), from = to.subtract(const Duration(days: 29));
  for (final id in g.habitIds) {
    final h = app.habits.byId(id);
    if (h != null) parts.add(habitRate(h, from, to));
  }
  final sg = app.savings.byId(g.savingsId);
  if (sg != null && sg.target > 0) parts.add((savedFor(app.txns.all, sg.id) / sg.target).clamp(0.0, 1.0));
  return parts;
}

/// Increment used by the quick +/- buttons of numeric goals.
double goalStep(Goal g) {
  if (g.target <= 0) return 1;
  final e = (math.log(g.target) / math.ln10).floor() - 1;
  return math.pow(10, math.max(0, e)).toDouble();
}

String fmtNum(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

String horizonLabel(GoalHorizon h) => t('goals.h.${h.name}');

/// Active goals first (nearest deadline first), done goals last.
List<Goal> sortGoals(Iterable<Goal> goals) {
  final l = goals.toList();
  l.sort((a, b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    final ad = a.deadline?.millisecondsSinceEpoch ?? (1 << 52);
    final bd = b.deadline?.millisecondsSinceEpoch ?? (1 << 52);
    return ad.compareTo(bd);
  });
  return l;
}
