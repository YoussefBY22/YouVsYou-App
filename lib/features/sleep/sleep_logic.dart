/// Pure helpers for the sleep feature (no Flutter imports).
library;

import 'dart:math' as math;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';

int minuteOfDay(DateTime d) => d.hour * 60 + d.minute;

/// Circular mean of times of day (minutes 0..1439). Handles values around midnight (23:50 and 00:10 → 00:00).
int circularMeanMinutes(List<int> minutes) {
  if (minutes.isEmpty) return 0;
  var s = 0.0, c = 0.0;
  for (final m in minutes) {
    final a = m / 1440 * 2 * math.pi;
    s += math.sin(a);
    c += math.cos(a);
  }
  var ang = math.atan2(s / minutes.length, c / minutes.length);
  if (ang < 0) ang += 2 * math.pi;
  return (ang / (2 * math.pi) * 1440).round() % 1440;
}

/// Circular standard deviation in minutes.
double circularStdMinutes(List<int> minutes) {
  if (minutes.length < 2) return 0;
  var s = 0.0, c = 0.0;
  for (final m in minutes) {
    final a = m / 1440 * 2 * math.pi;
    s += math.sin(a);
    c += math.cos(a);
  }
  final r = math.sqrt(s * s + c * c) / minutes.length;
  if (r >= 1) return 0;
  if (r <= 0) return 720;
  return math.sqrt(-2 * math.log(r)) * 1440 / (2 * math.pi);
}

/// 0..100: 100 = identical bedtimes, 0 = std-dev of 2 hours or more.
int consistencyScore(List<int> bedMinutes) {
  if (bedMinutes.length < 2) return 0;
  final sd = circularStdMinutes(bedMinutes);
  return (100 * (1 - sd / 120)).clamp(0, 100).round();
}

List<SleepLog> closedLogs(List<SleepLog> all) {
  final l = all.where((s) => !s.isOpen).toList();
  l.sort((a, b) => b.wake!.compareTo(a.wake!));
  return l;
}

/// Closed logs of the last [days] days (by wake date).
List<SleepLog> recentLogs(List<SleepLog> all, int days) {
  final from = today().subtract(Duration(days: days));
  return closedLogs(all).where((s) => s.nightOf.isAfter(from)).toList();
}

/// Minutes slept per night for the last [n] nights that have data, oldest first.
List<(DateTime, int)> nightTotals(List<SleepLog> all, int n) {
  final m = <String, int>{};
  final dates = <String, DateTime>{};
  for (final s in closedLogs(all)) {
    final k = dayKey(s.nightOf);
    m[k] = (m[k] ?? 0) + s.duration.inMinutes;
    dates[k] = s.nightOf;
  }
  final keys = m.keys.toList()..sort();
  final take = keys.length > n ? keys.sublist(keys.length - n) : keys;
  return [for (final k in take) (dates[k]!, m[k]!)];
}

/// Net minutes missing this week (Mon..today) versus [targetMin] per recorded night. 0 when in surplus.
int weeklySleepDebt(List<SleepLog> all, int targetMin) {
  final ws = startOfWeek(today());
  final per = <String, int>{};
  for (final s in closedLogs(all)) {
    if (s.nightOf.isBefore(ws)) continue;
    per[dayKey(s.nightOf)] = (per[dayKey(s.nightOf)] ?? 0) + s.duration.inMinutes;
  }
  var debt = 0;
  for (final v in per.values) {
    debt += targetMin - v;
  }
  return debt < 0 ? 0 : debt;
}

/// "7h 05m"
String fmtMinutes(num m) {
  final v = m.round().abs();
  final h = v ~/ 60, mm = v % 60;
  return h > 0 ? '${h}h ${two(mm)}m' : '${mm}m';
}

String fmtMod(int m) => '${two(m ~/ 60 % 24)}:${two(m % 60)}';
