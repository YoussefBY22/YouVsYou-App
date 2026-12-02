import '../work/work_logic.dart';
import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';

enum CalKind { event, task, workout, sleep, work, prayer }

/// One thing to draw on the calendar (event, task, workout, sleep block, work block, prayer marker).
class CalItem {
  final CalKind kind;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final Color? color; // null = resolved from theme by kind
  final Object? ref; // CalEvent / Task / WorkoutSession / SleepLog
  final bool done;
  const CalItem(this.kind, this.title, this.start, this.end, {this.allDay = false, this.color, this.ref, this.done = false});

  bool get timed => !allDay;
}

DateTime atTime(DateTime day, String hhmm) {
  final p = hhmm.split(':');
  return DateTime(day.year, day.month, day.day, int.tryParse(p[0]) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
}

/// Everything to show on [day]. Flags let the month view skip noisy layers.
List<CalItem> calItemsForDay(AppState app, DateTime day, {bool sleep = false, bool prayers = true, bool work = true}) {
  final d = dateOnly(day);
  final next = addDays(d, 1);
  final out = <CalItem>[];

  for (final e in app.events.all) {
    if (!e.occursOn(d)) continue;
    final (s, en) = e.occurrence(d);
    out.add(CalItem(CalKind.event, e.title, s, en, allDay: e.allDay, color: paletteColor(e.color), ref: e));
  }

  for (final tk in app.tasks.all) {
    final due = tk.due;
    if (due == null) continue;
    final hit = tk.isRecurring ? tk.occursOn(d) : sameDay(due, d);
    if (!hit) continue;
    final at = DateTime(d.year, d.month, d.day, due.hour, due.minute);
    out.add(CalItem(CalKind.task, tk.title, at, at.add(const Duration(minutes: 30)), allDay: !tk.hasTime, ref: tk, done: tk.isDoneOn(d)));
  }

  for (final w in app.workouts.all) {
    if (!sameDay(w.start, d)) continue;
    final name = app.workoutTypes.byId(w.typeId)?.name ?? t('calendar.workout');
    final end = w.end ?? DateTime.now();
    out.add(CalItem(CalKind.workout, name, w.start, end.isAfter(w.start) ? end : w.start.add(const Duration(minutes: 20)), ref: w));
  }

  if (sleep) {
    for (final s in app.sleep.all) {
      final end = s.wake ?? s.bed.add(const Duration(hours: 8));
      if (!end.isAfter(d) || !s.bed.isBefore(next)) continue;
      final a = s.bed.isBefore(d) ? d : s.bed;
      final b = end.isAfter(next) ? next : end;
      out.add(CalItem(CalKind.sleep, t('calendar.sleep'), a, b, ref: s));
    }
  }

  final st = app.settings;
  if (work && st.workEnabled && st.workDays.contains(d.weekday)) {
    out.add(CalItem(CalKind.work, t('common.work'), atTime(d, st.workStart), atTime(d, st.workEnd)));
  }
  if (work) {
    for (final c in commitmentsOf(st)) {
      if (c.days.contains(d.weekday)) out.add(CalItem(CalKind.work, c.title, atTime(d, c.start), atTime(d, c.end)));
    }
  }

  if (prayers) {
    final times = app.prayerCalc.compute(d);
    for (final s in PrayerSlot.values) {
      final label = s == PrayerSlot.dhuhr && d.weekday == DateTime.friday ? t('prayer.jumuah') : prayerName(s);
      out.add(CalItem(CalKind.prayer, label, times[s], times[s].add(const Duration(minutes: 15)), ref: s));
    }
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

/// Gaps of at least [minMin] between 07:00 and 23:00 not covered by work, events, workouts or prayers.
List<(DateTime, DateTime)> freeSlots(AppState app, DateTime day, {int minMin = 30}) {
  final d = dateOnly(day);
  var from = DateTime(d.year, d.month, d.day, 7);
  final to = DateTime(d.year, d.month, d.day, 23);
  final now = DateTime.now();
  if (sameDay(d, now) && now.isAfter(from)) {
    final m = ((now.minute + 4) ~/ 5) * 5;
    from = DateTime(now.year, now.month, now.day, now.hour).add(Duration(minutes: m));
  }
  final busy = <(DateTime, DateTime)>[];
  for (final it in calItemsForDay(app, d)) {
    if (it.kind == CalKind.sleep || it.kind == CalKind.task) continue;
    if (it.allDay) continue;
    if (it.kind == CalKind.prayer && it.ref == PrayerSlot.sunrise) continue;
    busy.add((it.start, it.end));
  }
  busy.sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(DateTime, DateTime)>[];
  var cursor = from;
  for (final b in busy) {
    if (b.$1.isAfter(cursor)) {
      final gapEnd = b.$1.isAfter(to) ? to : b.$1;
      if (gapEnd.difference(cursor).inMinutes >= minMin) out.add((cursor, gapEnd));
    }
    if (b.$2.isAfter(cursor)) cursor = b.$2;
    if (!cursor.isBefore(to)) break;
  }
  if (cursor.isBefore(to) && to.difference(cursor).inMinutes >= minMin) out.add((cursor, to));
  return out;
}

Color calColor(NzColors c, CalItem it) {
  if (it.color != null) return it.color!;
  return switch (it.kind) {
    CalKind.workout => c.accent,
    CalKind.task => c.info,
    CalKind.sleep => c.textFaint,
    CalKind.work => c.textMuted,
    CalKind.prayer => c.accent,
    CalKind.event => c.accent,
  };
}
