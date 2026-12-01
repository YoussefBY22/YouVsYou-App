/// "Your real day" items for the side-by-side timeline (calendar, workouts, tasks, prayers, sleep).
library;

import '../../core/i18n/i18n.dart';
import '../../core/utils/dates.dart';
import '../../data/models/models.dart';
import '../../logic/stats.dart';
import '../../state/app_state.dart';
import 'ideal_day.dart';
import 'rival_metrics.dart';

class YourItem {
  final DateTime start, end;
  final String title, sub;
  final IdealKind kind;
  final bool? good; // true = on target, false = missed/late, null = neutral
  const YourItem(this.start, this.end, this.title, this.kind, {this.sub = '', this.good});
}

String _place(String p) => I18n.has('rival.place.$p') ? I18n.tr('rival.place.$p') : p;

List<YourItem> yourDay(AppState app, DateTime d) {
  final day = dateOnly(d);
  final mid = day;
  final end = day.add(const Duration(days: 1));
  final out = <YourItem>[];

  for (final e in app.events.all.where((e) => e.occursOn(day) && !e.allDay)) {
    final (s, en) = e.occurrence(day);
    out.add(YourItem(s, en, e.title, e.kind == EventKind.focus ? IdealKind.deepWork : IdealKind.meeting));
  }
  for (final w in workoutsOn(app, day)) {
    out.add(YourItem(w.start, w.end ?? w.start.add(const Duration(minutes: 45)), app.workoutTypes.byId(w.typeId)?.name ?? 'Training', IdealKind.training,
        sub: '${w.activeTime.inMinutes} min', good: true));
  }
  for (final t in tasksForDay(app.tasks.all, day).where((t) => !t.isRecurring && t.hasTime && t.due != null && sameDay(t.due!, day))) {
    out.add(YourItem(t.due!, t.due!.add(Duration(minutes: t.estimateMin > 0 ? t.estimateMin : 30)), t.title, IdealKind.deepWork, good: t.isDone ? true : null));
  }
  final p = app.prayerDay(day);
  final times = prayerMapFor(app, day);
  for (final s in Salah.values) {
    final m = p.mark(s);
    if (m == PrayerMark.none) continue;
    final at = times[s.name]!;
    final place = p.places[s];
    final good = m == PrayerMark.onTime || m == PrayerMark.jamaah;
    out.add(YourItem(at, at.add(const Duration(minutes: 15)), I18n.tr('prayer.${s.name}'), IdealKind.prayer,
        sub: [I18n.tr('rival.mark.${m.name}'), if (place != null) _place(place)].join(' · '), good: good && (place == 'mosque' || m == PrayerMark.jamaah) ? true : (good ? null : false)));
  }
  for (final l in app.sleep.all.where((l) => l.wake != null && l.bed.isBefore(end) && l.wake!.isAfter(mid))) {
    final s = l.bed.isBefore(mid) ? mid : l.bed;
    final e = l.wake!.isAfter(end) ? end : l.wake!;
    out.add(YourItem(s, e, I18n.tr('rival.sleep'), IdealKind.sleep, sub: '${(l.duration.inMinutes / 60).toStringAsFixed(1)} h'));
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}
