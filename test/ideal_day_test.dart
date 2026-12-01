// ignore_for_file: avoid_print
// Run: /opt/sdk/dart-sdk/bin/dart run test/ideal_day_test.dart
import '../lib/features/rival/ideal_day.dart';
import '../lib/features/rival/rival_core.dart';
import '../lib/data/models/models.dart';
import '../lib/features/rival/ideal_defaults.dart';

var _failed = 0;
void check(String name, bool ok, [Object? detail]) {
  print('${ok ? 'PASS' : 'FAIL'}  $name${ok || detail == null ? '' : '  → $detail'}');
  if (!ok) _failed++;
}

Map<String, DateTime> times(DateTime d, List<String> hhmm) {
  const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
  return {
    for (var i = 0; i < 6; i++) keys[i]: DateTime(d.year, d.month, d.day, int.parse(hhmm[i].split(':')[0]), int.parse(hhmm[i].split(':')[1])),
  };
}

bool noOverlap(List<IdealBlock> b) {
  for (var i = 1; i < b.length; i++) {
    if (b[i].start.isBefore(b[i - 1].end)) return false;
  }
  return true;
}

void scenario(String name, DateTime day, List<String> pt, bool work, {List<FixedBlock> fixed = const [], String training = 'Push', int wake = 300}) {
  final plan = planIdealDay(
    day: day,
    prayerTimes: times(day, pt),
    workDay: work,
    workStartMin: 540,
    workEndMin: 1020,
    fixed: fixed,
    topTasks: ['Supabase sync', 'Invoice client', 'Read chapter'],
    wakeMin: wake,
    sleepTargetMin: 450,
    focus: 'business',
    trainingType: training,
  );
  print('--- $name');
  for (final b in plan) {
    print('  $b');
  }
  check('$name: no overlaps', noOverlap(plan), plan);
  for (final s in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
    check('$name: prayer $s present', plan.any((b) => b.kind == IdealKind.prayer && b.slot == s));
  }
  final fajrB = plan.firstWhere((b) => b.slot == 'fajr');
  final wakeB = plan.where((b) => b.key == 'rival.blk.wake');
  check('$name: wake before Fajr', wakeB.isNotEmpty && wakeB.first.start.isBefore(fajrB.start), wakeB);
  check('$name: day continuous', plan.first.start == day && plan.last.end.difference(day).inMinutes == 1440, '${plan.first} ${plan.last}');
  for (final f in fixed) {
    check('$name: "${f.title}" appears', plan.any((b) => b.fixed && b.title == f.title && !b.start.isBefore(f.start) && !b.end.isAfter(f.end)));
  }
}

void main() {
  // Tunis, 1 Dec 2026 (Tuesday) – winter
  final d = DateTime(2026, 12, 1);
  final winter = ['05:41', '07:13', '12:08', '14:44', '17:03', '18:35'];
  final meeting = FixedBlock(DateTime(2026, 12, 1, 10), DateTime(2026, 12, 1, 11), 'Sprint review');
  scenario('workday+meeting', d, winter, true, fixed: [meeting]);
  // a meeting colliding with Dhuhr: prayer kept, meeting split around it
  scenario('meeting over dhuhr', d, winter, true, fixed: [FixedBlock(DateTime(2026, 12, 1, 11, 50), DateTime(2026, 12, 1, 12, 40), 'Client call')]);
  // Saturday, summer times
  scenario('weekend summer', DateTime(2026, 6, 20), ['03:50', '05:45', '12:30', '16:20', '19:55', '21:30'], false, training: 'Calisthenics');
  // Friday workday (Jumu'ah)
  scenario('friday', DateTime(2026, 12, 4), winter, true, training: '');

  final inMeeting = blockAt(planIdealDay(day: d, prayerTimes: times(d, winter), workDay: true, workStartMin: 540, workEndMin: 1020, fixed: [meeting], topTasks: const [], wakeMin: 300, sleepTargetMin: 450, focus: 'career', trainingType: ''), DateTime(2026, 12, 1, 10, 30));
  check('blockAt finds meeting', inMeeting?.title == 'Sprint review', inMeeting);

  // ── scoring ──
  final std = {for (final s in defaultStandards()) s.metric: s};
  check('score higher-is-better', standardScore(std['deep_work_min']!, 60) == 0.5);
  check('score lowerIsBetter ok', standardScore(std['social_min']!, 8) == 1);
  check('score lowerIsBetter over', standardScore(std['social_min']!, 20) == 0.5);
  check('score wake late', (standardScore(std['wake_time']!, 390) - 0.5).abs() < 1e-9);
  check('score missing = 0', standardScore(std['deep_work_min']!, null) == 0);
  final inputs = DayInputs(
    day: d,
    prayer: PrayerDay(day: '2026-12-01', marks: {Salah.fajr: PrayerMark.jamaah, Salah.dhuhr: PrayerMark.onTime}, places: {Salah.fajr: 'mosque'}),
    log: DayLog(day: '2026-12-01', values: {'social_min': 10, 'deep_work_min': 120}),
    habitsDone: 1,
    habitsDue: 2,
  );
  final r = duelFrom(defaultStandards(), inputs);
  check('duel match in range', r.match > 0 && r.match < 100, r.match);
  check('duel skips n/a rows', r.rows.where((x) => !x.applies).length == 3, r.rows.map((x) => '${x.standard.metric}:${x.applies}').join(','));
  check('streak', matchStreak([90, 85, 40, 90, 95, 10]) == 2 && matchStreak([90, 85, 40, 90, 95]) == 2);

  print(_failed == 0 ? '\nALL OK' : '\n$_failed FAILED');
  if (_failed > 0) throw Exception('failed');
}
