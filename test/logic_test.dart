// ignore_for_file: avoid_print
// Pure-Dart checks for the core logic. Run: dart run test/logic_test.dart
// (no Flutter needed — these files don't import Flutter).
import 'dart:convert';

import '../lib/core/utils/dates.dart';
import '../lib/core/utils/sha256.dart';
import '../lib/data/models/models.dart';
import '../lib/data/store/local_store.dart';
import '../lib/logic/hijri.dart';
import '../lib/logic/prayer_times.dart';
import '../lib/logic/stats.dart';

var _failed = 0;
void check(String name, bool ok, [Object? detail]) {
  print('${ok ? 'PASS' : 'FAIL'}  $name${ok || detail == null ? '' : '  → $detail'}');
  if (!ok) _failed++;
}

Future<void> main() async {
  // ── prayer times vs. Tunisian Ministry timetable (Tunis) ──
  const calc = PrayerCalculator(lat: 36.8065, lng: 10.1815);
  final ref = {
    DateTime(2026, 11, 9): ['05:22', '06:51', '12:03', '14:53', '17:15', '18:43'],
    DateTime(2026, 12, 1): ['05:41', '07:13', '12:08', '14:44', '17:03', '18:35'],
  };
  ref.forEach((day, expected) {
    final t = calc.compute(day);
    for (var i = 0; i < 6; i++) {
      final got = t[PrayerSlot.values[i]];
      final e = expected[i].split(':');
      final diff = (got.hour * 60 + got.minute) - (int.parse(e[0]) * 60 + int.parse(e[1]));
      check('prayer ${dayKey(day)} ${PrayerSlot.values[i].name} ±1min', diff.abs() <= 1, '${hm(got)} vs ${expected[i]}');
    }
  });
  final (slot, at) = calc.next(DateTime(2026, 12, 1, 13, 0));
  check('next prayer after 13:00 is Asr', slot == PrayerSlot.asr && at.hour == 14, '$slot $at');
  final (s2, a2) = calc.next(DateTime(2026, 12, 1, 22, 0));
  check('next prayer after Isha is tomorrow Fajr', s2 == PrayerSlot.fajr && a2.day == 2, '$s2 $a2');
  check('qibla from Tunis ≈ 113°', (calc.qibla() - 112.7).abs() < 1.5, calc.qibla());

  // ── hijri ──
  check('hijri 5 Aug 2026 = 21 Safar 1448', HijriDate.fromGregorian(DateTime(2026, 8, 5)).toString() == '21 Safar 1448');

  // ── sha / pin ──
  check('sha256("abc")', Sha256.hex('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
  check('pin hash stable', Sha256.hashPin('0000', 's') == Sha256.hashPin('0000', 's') && Sha256.hashPin('0000', 's') != Sha256.hashPin('0001', 's'));

  // ── habits ──
  final t0 = today();
  final h = Habit(id: 'h', name: 'x', createdAt: t0.subtract(const Duration(days: 20)));
  for (var i = 1; i <= 5; i++) {
    h.log[dayKey(t0.subtract(Duration(days: i)))] = 1;
  }
  check('streak counts back from yesterday when today not done', habitStreak(h) == 5, habitStreak(h));
  h.log[dayKey(t0)] = 1;
  check('streak includes today when done', habitStreak(h) == 6);

  // ── budget period with salary day ──
  final (ps, pe) = budgetPeriod(DateTime(2026, 12, 3), 25);
  check('budget period (salary day 25)', dayKey(ps) == '2026-11-25' && dayKey(pe) == '2026-12-24', '$ps → $pe');
  final txns = [
    Txn(id: 'a', type: TxnType.expense, amount: 10, categoryId: 'c', date: DateTime(2026, 12, 1)),
    Txn(id: 'b', type: TxnType.expense, amount: 5.5, categoryId: 'c', date: DateTime(2026, 11, 26)),
    Txn(id: 'c', type: TxnType.income, amount: 900, categoryId: 'i', date: DateTime(2026, 11, 30)),
    Txn(id: 'd', type: TxnType.expense, amount: 99, categoryId: 'c', date: DateTime(2026, 11, 10)),
  ];
  check('sum expenses in period', sumTxns(txns, TxnType.expense, ps, pe) == 15.5);

  // ── recurring posting ──
  final rule = RecurringRule(id: 'r', name: 'Salary', amount: 1000, categoryId: 'inc', day: 25, lastPosted: '2026-10-25');
  final due = dueRecurring([rule], DateTime(2026, 12, 3));
  check('recurring posts missed salary once per month', due.length == 1 && dayKey(due.first.$2) == '2026-11-25', due.map((e) => dayKey(e.$2)).toList());

  // ── tasks ──
  final rec = Task(id: 'r1', title: 'Push-ups', recurrence: Recurrence.daily, createdAt: t0.subtract(const Duration(days: 3)));
  final over = Task(id: 'o1', title: 'Overdue', due: t0.subtract(const Duration(days: 2)));
  final list = tasksForDay([rec, over], t0);
  check('today includes recurring and overdue', list.length == 2);

  // ── local store + last-write-wins merge ──
  final files = <String, String>{};
  final store = LocalStore((n) async => files[n], (n, c) async => files[n] = c);
  store.put('tasks', 't1', {'id': 't1', 'title': 'local'});
  final localMs = store.dirtyRecords().first.updatedMs;
  final older = Rec(collection: 'tasks', id: 't1', data: {'id': 't1', 'title': 'remote-old'}, updatedMs: localMs - 1000);
  check('older remote does not overwrite', !store.applyRemote(older) && store.get('tasks', 't1')!['title'] == 'local');
  final newer = Rec(collection: 'tasks', id: 't1', data: {'id': 't1', 'title': 'remote-new'}, updatedMs: localMs + 1000);
  check('newer remote wins', store.applyRemote(newer) && store.get('tasks', 't1')!['title'] == 'remote-new');
  store.delete('tasks', 't1');
  check('delete creates dirty tombstone', store.get('tasks', 't1') == null && store.dirtyRecords().any((r) => r.deleted));
  await store.flush();
  final reloaded = LocalStore((n) async => files[n], (n, c) async => files[n] = c);
  await reloaded.load();
  check('persist + reload keeps tombstone', reloaded.dirtyRecords().length == 1);
  final backup = jsonEncode({'collections': {'habits': [h.toJson()]}});
  check('import backup', reloaded.importAll(jsonDecode(backup) as Map<String, dynamic>) == 1 && reloaded.get('habits', 'h') != null);

  // ── XP ──
  final xp = computeXp(habits: [h], tasks: [], prayers: [], workouts: [], sleep: []);
  check('xp from 6 habit checks = 60', xp.total == 60 && xp.level == 1);

  print(_failed == 0 ? '\nAll checks passed.' : '\n$_failed check(s) FAILED.');
  if (_failed > 0) throw Exception('logic tests failed');
}
