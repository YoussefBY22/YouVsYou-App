import '../../core/utils/dates.dart';
import '../../data/models/models.dart';
import '../../logic/stats.dart';
import '../../state/app_state.dart';
import 'rival_metrics.dart';

/// The "best version" works every day: it earns, each day, the XP of every goal you set
/// (all habits, all planned tasks, 5 prayers on time — at the mosque if that is a standard —,
/// the scheduled workout, a full night of sleep). You earn the XP of what you really did.
/// Same scale as [computeXp].
class IdealRace {
  final DateTime start;
  final int you, ideal;
  final List<(DateTime, int, int)> last7; // day, you, ideal
  const IdealRace(this.start, this.you, this.ideal, this.last7);
  int get gap => ideal - you;
  double get ratio => ideal == 0 ? 1 : (you / ideal).clamp(0, 1).toDouble();
  int get days => today().difference(start).inDays + 1;
}

/// First day the app has data for (capped to one year back).
DateTime raceStart(AppState app) {
  final t0 = today();
  var first = t0;
  void see(DateTime? d) {
    if (d != null && d.isBefore(first)) first = dateOnly(d);
  }

  for (final h in app.habits.all) {
    see(h.createdAt);
  }
  for (final x in app.tasks.all) {
    see(x.createdAt);
  }
  for (final p in app.prayers.all) {
    see(DateTime.tryParse(p.day));
  }
  for (final s in app.sleep.all) {
    see(s.nightOf);
  }
  for (final w in app.workouts.all) {
    see(w.start);
  }
  final cap = addDays(t0, -365);
  return first.isBefore(cap) ? cap : first;
}

bool _mosqueStandard(AppState app) => standardsOf(app).any((s) => s.enabled && s.metric == 'prayers_mosque');

/// XP the best version earns on [day].
int idealXpOn(AppState app, DateTime day) {
  var xp = 0;
  final habits = app.habits.all.where((h) => !h.archived && !dateOnly(h.createdAt).isAfter(day)).toList();
  final (_, due) = habitsDay(habits, day);
  xp += due * 10;
  for (final x in tasksForDay(app.tasks.all, day)) {
    if (x.isRecurring) {
      xp += 10;
    } else if (x.status != TaskStatus.failed) {
      xp += 15 + (x.priority >= 2 ? 10 : 0);
    }
  }
  xp += 5 * (_mosqueStandard(app) ? 25 : 20);
  if (trainingTypeFor(app, day).isNotEmpty) xp += 40;
  xp += 15; // a full night
  return xp;
}

/// XP you really earned on [day] (same rules as [computeXp], split by day).
int youXpOn(AppState app, DateTime day) {
  var xp = 0;
  final k = dayKey(day);
  for (final h in app.habits.all) {
    if ((h.log[k] ?? 0) >= h.target) xp += 10;
  }
  for (final x in app.tasks.all) {
    if (x.isRecurring) {
      if (x.doneDays.contains(k)) xp += 10;
    } else if (x.isDone && x.doneAt != null && sameDay(x.doneAt!, day)) {
      xp += 15 + (x.priority >= 2 ? 10 : 0);
    }
  }
  final p = app.prayerDay(day);
  for (final s in Salah.values) {
    final m = p.mark(s);
    if (m == PrayerMark.jamaah) xp += 25;
    if (m == PrayerMark.onTime) xp += 20;
    if (m == PrayerMark.late || m == PrayerMark.qada) xp += 8;
  }
  xp += app.workouts.all.where((w) => !w.isLive && sameDay(w.start, day)).length * 40;
  xp += app.sleep.all.where((l) => !l.isOpen && sameDay(l.nightOf, day) && (l.duration.inMinutes - app.settings.sleepTargetMin).abs() <= 45).length * 15;
  return xp;
}

IdealRace idealRace(AppState app) {
  final start = raceStart(app);
  final t0 = today();
  var you = 0, ideal = 0;
  final last7 = <(DateTime, int, int)>[];
  for (var d = start; !d.isAfter(t0); d = addDays(d, 1)) {
    final y = youXpOn(app, d), i = idealXpOn(app, d);
    you += y;
    ideal += i;
    if (t0.difference(d).inDays < 7) last7.add((d, y, i));
  }
  return IdealRace(start, you, ideal, last7);
}
