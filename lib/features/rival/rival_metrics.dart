/// AppState glue for the duel: measures a day from real data and builds the ideal plan.
library;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';
import '../../logic/prayer_times.dart';
import '../../logic/stats.dart';
import '../../state/app_state.dart';
import '../overview/overview_logic.dart';
import 'ideal_day.dart';
import 'ideal_defaults.dart';
import 'rival_core.dart';

export 'rival_core.dart';

int parseHm(String s, [int fallback = 0]) {
  final p = s.split(':');
  if (p.length != 2) return fallback;
  final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
  return h == null || m == null ? fallback : h * 60 + m;
}

String minToHm(num min) {
  final m = ((min.round() % 1440) + 1440) % 1440;
  return '${two(m ~/ 60)}:${two(m % 60)}';
}

// ───────────────────────── standards ─────────────────────────

/// Seeds the default standards the first time (stable ids, so both devices agree).
void ensureIdealSeeded(AppState app) {
  if (!app.ideal.isEmpty) return;
  final s = app.settings;
  app.ideal.saveAll(defaultStandards(wakeMin: parseHm(s.idealWake, 300), sleepTargetMin: s.sleepTargetMin));
  app.ideal.save(defaultRotationConfig());
}

/// User-visible standards sorted by order (hidden config records excluded).
List<IdealStandard> standardsOf(AppState app) {
  // not seeded yet (the Rival page was never opened): read the same defaults it will save,
  // so the race and the duel give the same numbers before and after that first visit
  if (app.ideal.isEmpty) {
    final s = app.settings;
    return defaultStandards(wakeMin: parseHm(s.idealWake, 300), sleepTargetMin: s.sleepTargetMin);
  }
  final l = app.ideal.all.where((s) => !s.metric.startsWith('config:')).toList();
  l.sort((a, b) => a.order.compareTo(b.order));
  return l;
}

List<String> trainingRotation(AppState app) {
  final c = app.ideal.byId(rotationConfigId);
  return c == null ? List.of(defaultRotation) : parseRotation(c.title);
}

void saveTrainingRotation(AppState app, List<String> rotation) {
  final c = app.ideal.byId(rotationConfigId) ?? defaultRotationConfig();
  c.title = joinRotation(rotation);
  app.ideal.save(c);
}

String trainingTypeFor(AppState app, DateTime day) => trainingTypeForWeekday(trainingRotation(app), day.weekday);

// ───────────────────────── measuring ─────────────────────────

double allowancePerDay(AppState app, DateTime day) {
  final b = app.settings.monthlyBudget;
  if (b <= 0) return 0;
  final (from, to) = budgetPeriod(day, app.settings.monthStartDay);
  return b / (to.difference(from).inDays + 1);
}

bool isWorkDay(AppState app, DateTime day) => app.settings.workEnabled && app.settings.workDays.contains(day.weekday);

List<WorkoutSession> workoutsOn(AppState app, DateTime day) => app.workouts.all.where((w) => !w.isLive && sameDay(w.start, day)).toList();

List<SleepLog> sleepOn(AppState app, DateTime day) => app.sleep.all.where((l) => !l.isOpen && sameDay(l.nightOf, day)).toList();

DayInputs inputsFor(AppState app, DateTime d) {
  final day = dateOnly(d);
  final sl = sleepOn(app, day);
  final (hd, hu) = habitsDay(app.habits.all, day);
  final tasks = tasksForDay(app.tasks.all, day);
  final wk = workoutsOn(app, day);
  final spent = sumTxns(app.txns.all, TxnType.expense, day, day);
  return DayInputs(
    day: day,
    prayer: app.prayerDay(day),
    log: app.dayLog(day),
    wakeMin: sl.isEmpty ? null : sl.map((l) => l.wake!.hour * 60 + l.wake!.minute).reduce((a, b) => a < b ? a : b),
    sleepMin: sl.isEmpty ? null : sl.fold<double>(0, (p, l) => p + l.duration.inMinutes),
    habitsDone: hd,
    habitsDue: hu,
    tasksDone: tasks.where((t) => t.isDoneOn(day)).length,
    tasksTotal: tasks.length,
    workouts: wk.length,
    trainMin: wk.fold<double>(0, (p, w) => p + w.activeTime.inMinutes),
    spent: spent,
    allowance: allowancePerDay(app, day),
    trainingScheduled: trainingTypeFor(app, day).isNotEmpty,
  );
}

/// Measured value of [metric] on [day] (null = no data).
double? actualValue(AppState app, String metric, DateTime day) => metricValue(metric, inputsFor(app, day));

/// The duel of one day: per-standard rows + overall match %.
DuelDay duel(AppState app, DateTime day) => duelFrom(standardsOf(app), inputsFor(app, day));

double lifeScoreOf(AppState app, DateTime day) =>
    lifeScore(day, habits: app.habits.all, tasks: app.tasks.all, prayerDay: app.prayerDay);

/// Match % for each day in from..to.
List<double> matchSeries(AppState app, DateTime from, DateTime to) => [for (final d in daysBetween(from, to)) duel(app, d).match];

/// Days in a row (ending today, or yesterday if today is not done yet) with match ≥ 80%.
int matchStreakOf(AppState app) {
  final n = today();
  return matchStreak(matchSeries(app, n.subtract(const Duration(days: 60)), n));
}

// ───────────────────────── ideal plan ─────────────────────────

Map<String, DateTime> prayerMapFor(AppState app, DateTime day) {
  final t = app.prayerCalc.compute(day);
  return {for (final s in PrayerSlot.values) s.name: t[s]};
}

List<FixedBlock> fixedFor(AppState app, DateTime day) {
  final out = <FixedBlock>[];
  for (final e in app.events.all.where((e) => e.occursOn(day) && !e.allDay && e.kind != EventKind.reminder)) {
    final (s, en) = e.occurrence(day);
    out.add(FixedBlock(s, en, e.title, kind: e.kind == EventKind.focus ? IdealKind.deepWork : IdealKind.meeting, detail: e.notes));
  }
  for (final t in tasksForDay(app.tasks.all, day).where((t) => !t.isRecurring && t.hasTime && t.due != null && sameDay(t.due!, day))) {
    out.add(FixedBlock(t.due!, t.due!.add(Duration(minutes: t.estimateMin > 0 ? t.estimateMin : 30)), t.title, kind: IdealKind.deepWork));
  }
  return out;
}

List<String> topTasksFor(AppState app, DateTime day) {
  final l = tasksForDay(app.tasks.all, day).where((t) => !t.isDoneOn(day) && !t.hasTime).toList();
  if (l.isEmpty) {
    final open = app.tasks.all.where((t) => !t.isRecurring && !t.isClosed).toList()..sort((a, b) => b.priority.compareTo(a.priority));
    return open.take(3).map((t) => t.title).toList();
  }
  return l.take(3).map((t) => t.title).toList();
}

List<IdealBlock> idealPlan(AppState app, DateTime d, {PlanTr? tr}) {
  final day = dateOnly(d);
  final s = app.settings;
  return planIdealDay(
    day: day,
    prayerTimes: prayerMapFor(app, day),
    workDay: isWorkDay(app, day),
    workStartMin: parseHm(s.workStart, 540),
    workEndMin: parseHm(s.workEnd, 1020),
    fixed: fixedFor(app, day),
    topTasks: topTasksFor(app, day),
    wakeMin: parseHm(s.idealWake, 300),
    sleepTargetMin: s.sleepTargetMin,
    focus: s.idealFocus,
    trainingType: trainingTypeFor(app, day),
    tr: tr,
  );
}

/// Did the real day match this ideal block? null = not computable / not over yet.
bool? blockMatch(AppState app, DateTime day, IdealBlock b, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (b.fixed || b.end.isAfter(n)) return null;
  switch (b.kind) {
    case IdealKind.prayer:
      final slot = Salah.values.where((x) => x.name == b.slot).firstOrNull;
      if (slot == null) return null;
      final p = app.prayerDay(day);
      final atMosque = p.places[slot] == 'mosque' || p.mark(slot) == PrayerMark.jamaah;
      final onTime = p.mark(slot) == PrayerMark.onTime || p.mark(slot) == PrayerMark.jamaah;
      return _atWork(b) ? onTime : onTime && atMosque;
    case IdealKind.training:
      return workoutsOn(app, day).isNotEmpty;
    case IdealKind.quran:
      final v = app.dayLog(day).value('custom:quran');
      return v != null && v >= b.minutes * 0.8;
    case IdealKind.rest:
      if (b.key == 'rival.blk.wake') {
        final w = actualValue(app, 'wake_time', day);
        return w == null ? null : w <= b.start.difference(DateTime(day.year, day.month, day.day)).inMinutes + 15;
      }
      return null;
    default:
      return null;
  }
}

bool _atWork(IdealBlock b) => b.minutes <= 15;

/// Hours the real calendar says you are busy right now (event/workout/sleep), for the live line.
String? currentRealActivity(AppState app, DateTime now) {
  final w = app.liveWorkout;
  if (w != null) return app.workoutTypes.byId(w.typeId)?.name ?? 'Training';
  for (final e in app.events.all.where((e) => e.occursOn(now) && !e.allDay)) {
    final (s, en) = e.occurrence(now);
    if (!now.isBefore(s) && now.isBefore(en)) return e.title;
  }
  return null;
}
