/// Rule-based planner of the "ideal you" day (Flutter-free).
///
/// Order of precedence when two things want the same minutes:
/// prayers > the user's real events (meetings, timed tasks) > anchored routine
/// (sleep, commute, work) > flexible blocks (Quran, deep work, training, family…).
/// The result never overlaps and always covers the whole day.
library;

import 'dart:math' as math;

enum IdealKind { prayer, deepWork, work, meeting, training, quran, family, review, sleep, commute, meal, rest }

/// Something already fixed in the user's real day (meeting, event, timed task).
class FixedBlock {
  final DateTime start, end;
  final String title;
  final IdealKind kind;
  final String detail;
  const FixedBlock(this.start, this.end, this.title, {this.kind = IdealKind.meeting, this.detail = ''});
}

class IdealBlock {
  final DateTime start, end;
  final String key; // i18n key of the title (translated through the `tr` callback)
  final String title;
  final IdealKind kind;
  final String detail;
  final String? slot; // fajr|dhuhr|asr|maghrib|isha for prayers
  final bool fixed; // comes from the user's real calendar
  const IdealBlock({required this.start, required this.end, required this.key, required this.title, required this.kind, this.detail = '', this.slot, this.fixed = false});
  int get minutes => end.difference(start).inMinutes;
  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);
  @override
  String toString() => '${start.hour}:${start.minute.toString().padLeft(2, '0')}-${end.hour}:${end.minute.toString().padLeft(2, '0')} $title [$kind]';
}

typedef PlanTr = String Function(String key, Map<String, Object?> args);
String _keyTr(String k, Map<String, Object?> a) => a.isEmpty ? k : '$k ${a.values.join(' ')}';

/// Block active at [now] (null if outside the plan).
IdealBlock? blockAt(List<IdealBlock> blocks, DateTime now) {
  for (final b in blocks) {
    if (b.contains(now)) return b;
  }
  return null;
}

class _P {
  int s, e;
  final String key;
  final Map<String, Object?> args;
  final IdealKind kind;
  final String detailKey;
  final Map<String, Object?> detailArgs;
  final String? slot;
  final bool fixed;
  final String? rawTitle;
  final String rawDetail;
  _P(this.s, this.e, this.key, this.kind, {this.args = const {}, this.detailKey = '', this.detailArgs = const {}, this.slot, this.fixed = false, this.rawTitle, this.rawDetail = ''});
  _P cut(int a, int b) => _P(a, b, key, kind, args: args, detailKey: detailKey, detailArgs: detailArgs, slot: slot, fixed: fixed, rawTitle: rawTitle, rawDetail: rawDetail);
}

List<IdealBlock> planIdealDay({
  required DateTime day,
  required Map<String, DateTime> prayerTimes,
  required bool workDay,
  required int workStartMin,
  required int workEndMin,
  required List<FixedBlock> fixed,
  required List<String> topTasks,
  required int wakeMin,
  required int sleepTargetMin,
  required String focus,
  required String trainingType,
  PlanTr? tr,
}) {
  final T = tr ?? _keyTr;
  final mid = DateTime(day.year, day.month, day.day);
  int m(String k) => prayerTimes[k]!.difference(mid).inMinutes;
  final fajr = m('fajr'), dhuhr = m('dhuhr'), asr = m('asr'), maghrib = m('maghrib'), isha = m('isha');
  final isWork = workDay && workEndMin > workStartMin;
  final placed = <_P>[];

  // ───────── placement helpers ─────────
  void addPieces(_P p, {int minPiece = 10}) {
    var pieces = <(int, int)>[(p.s, p.e)];
    for (final o in placed) {
      final next = <(int, int)>[];
      for (final (a, b) in pieces) {
        if (o.e <= a || o.s >= b) {
          next.add((a, b));
        } else {
          if (o.s > a) next.add((a, o.s));
          if (o.e < b) next.add((o.e, b));
        }
      }
      pieces = next;
    }
    for (final (a, b) in pieces) {
      if (b - a >= minPiece) placed.add(p.cut(a, b));
    }
  }

  List<(int, int)> gaps(int from, int to) {
    final occ = [for (final p in placed) (p.s, p.e)]..sort((a, b) => a.$1.compareTo(b.$1));
    final out = <(int, int)>[];
    var cur = from;
    for (final (a, b) in occ) {
      if (b <= cur) continue;
      if (a >= to) break;
      if (a > cur) out.add((cur, math.min(a, to)));
      cur = math.max(cur, b);
    }
    if (cur < to) out.add((cur, to));
    return out;
  }

  /// Places [p] (duration [dur], at least [minDur]) in the first free gap of [from]..[to].
  _P? flex(_P p, int from, int to, int dur, int minDur) {
    final g = gaps(from, math.min(to, 1440));
    (int, int)? slot;
    for (final x in g) {
      if (x.$2 - x.$1 >= dur) {
        slot = (x.$1, x.$1 + dur);
        break;
      }
    }
    if (slot == null) {
      (int, int)? best;
      for (final x in g) {
        if (x.$2 - x.$1 >= minDur && (best == null || x.$2 - x.$1 > best.$2 - best.$1)) best = x;
      }
      if (best != null) slot = (best.$1, math.min(best.$2, best.$1 + dur));
    }
    if (slot == null) return null;
    final c = p.cut(slot.$1, slot.$2);
    placed.add(c);
    return c;
  }

  String task(int i) => topTasks.isEmpty ? '' : (i < topTasks.length ? topTasks[i] : topTasks.first);

  // ───────── 1. prayers (always kept) ─────────
  final fri = day.weekday == DateTime.friday;
  _P prayer(String slot, int t) {
    final jumuah = slot == 'dhuhr' && fri;
    final inWork = isWork && t >= workStartMin && t < workEndMin;
    if (jumuah) {
      return _P(t - 15, t + 45, 'prayer.jumuah', IdealKind.prayer, slot: slot, detailKey: 'rival.place.mosque');
    }
    if (inWork) {
      return _P(t, t + 15, 'prayer.$slot', IdealKind.prayer, slot: slot, detailKey: 'rival.place.workBreak');
    }
    return _P(t - 10, t + 15, 'prayer.$slot', IdealKind.prayer, slot: slot, detailKey: 'rival.place.mosque');
  }

  final prayers = {for (final e in {'fajr': fajr, 'dhuhr': dhuhr, 'asr': asr, 'maghrib': maghrib, 'isha': isha}.entries) e.key: prayer(e.key, e.value)};
  for (final p in prayers.values) {
    placed.add(p);
  }

  // ───────── 2. the user's real events ─────────
  final fx = [...fixed]..sort((a, b) => a.start.compareTo(b.start));
  for (final f in fx) {
    final s = f.start.difference(mid).inMinutes.clamp(0, 1440);
    final e = f.end.difference(mid).inMinutes.clamp(0, 1440);
    if (e <= s) continue;
    addPieces(_P(s, e, f.title, f.kind, fixed: true, rawTitle: f.title, rawDetail: f.detail), minPiece: 5);
  }

  // ───────── 3. anchored routine ─────────
  final wake = math.min(wakeMin, fajr - 25);
  final fajrStart = prayers['fajr']!.s;
  final ishaEnd = prayers['isha']!.e;
  var bed = 1440 + wake - sleepTargetMin;
  bed = math.min(1440, math.max(bed, ishaEnd + 45));
  final sleepH = (1440 - bed + wake) / 60;

  addPieces(_P(0, wake, 'rival.blk.sleep', IdealKind.sleep));
  addPieces(_P(wake, fajrStart, 'rival.blk.wake', IdealKind.rest, detailKey: 'rival.blk.wakeD'), minPiece: 5);
  addPieces(_P(bed, 1440, 'rival.blk.sleep', IdealKind.sleep, detailKey: 'rival.blk.sleepD', detailArgs: {'h': sleepH.toStringAsFixed(1), 'wake': _hm(wake)}), minPiece: 5);
  addPieces(_P(bed - 30, bed, 'rival.blk.wind', IdealKind.rest, detailKey: 'rival.blk.windD'), minPiece: 5);
  final reviewStart = bed - 45;
  addPieces(_P(reviewStart, bed - 30, 'rival.blk.review', IdealKind.review, detailKey: 'rival.blk.reviewD'), minPiece: 5);

  if (isWork) {
    addPieces(_P(workStartMin - 30, workStartMin, 'rival.blk.commute', IdealKind.commute), minPiece: 5);
    addPieces(_P(workStartMin - 60, workStartMin - 30, 'rival.blk.getReady', IdealKind.meal), minPiece: 5);
    addPieces(_P(workEndMin, workEndMin + 30, 'rival.blk.commuteHome', IdealKind.commute), minPiece: 5);
    if (dhuhr + 15 >= workStartMin && dhuhr + 45 <= workEndMin) {
      addPieces(_P(dhuhr + 15, dhuhr + 45, 'rival.blk.lunch', IdealKind.meal), minPiece: 10);
    }
    addPieces(_P(workStartMin, workEndMin, 'rival.blk.work', IdealKind.work, detailKey: 'rival.blk.workD', detailArgs: {'a': _hm(workStartMin), 'b': _hm(workEndMin)}));
  }

  // ───────── 4. flexible blocks, in time order ─────────
  var cursor = prayers['fajr']!.e;
  final q = flex(_P(0, 0, 'rival.blk.quran', IdealKind.quran, detailKey: 'rival.blk.quranD'), cursor, cursor + 120, 20, 10);
  if (q != null) cursor = q.e;

  _P deep(int i, {String? k}) => _P(0, 0, task(i).isEmpty ? 'rival.blk.deep0' : 'rival.blk.deep', IdealKind.deepWork,
      args: {'task': task(i)}, detailKey: 'rival.blk.deepD');
  final trainP = trainingType.isEmpty ? null : _P(0, 0, 'rival.blk.training', IdealKind.training, args: {'type': trainingType}, detailKey: 'rival.blk.trainD');
  var trainDone = trainP == null;
  var eve = cursor;

  if (isWork) {
    final d = flex(deep(0), cursor, workStartMin - 60, 150, 25);
    if (d != null) cursor = d.e;
    eve = workEndMin + 30;
  } else {
    final dhStart = prayers['dhuhr']!.s;
    final d1 = flex(deep(0), cursor, dhStart, 120, 40);
    if (d1 != null) cursor = d1.e;
    final bf = flex(_P(0, 0, 'rival.blk.breakfast', IdealKind.meal), cursor, cursor + 150, 30, 15);
    if (bf != null) cursor = bf.e;
    if (trainP != null) {
      final tr1 = flex(trainP, cursor, dhStart, 60, 40);
      if (tr1 != null) {
        cursor = tr1.e;
        trainDone = true;
      }
    }
    final out = flex(_P(0, 0, 'rival.blk.familyOut', IdealKind.family, detailKey: 'rival.blk.familyD'), cursor, dhStart, 120, 45);
    if (out != null) cursor = out.e;
    final dhEnd = prayers['dhuhr']!.e;
    final lunch = flex(_P(0, 0, 'rival.blk.lunchFamily', IdealKind.family), dhEnd, dhEnd + 150, 60, 30);
    if (lunch != null) cursor = lunch.e;
    // up before Fajr: a nap after lunch pays the sleep back
    final nap = flex(_P(0, 0, 'rival.blk.nap', IdealKind.rest, detailKey: 'rival.blk.napD'), cursor, prayers['asr']!.s, 60, 25);
    if (nap != null) cursor = nap.e;
    final d2 = flex(deep(1), cursor, prayers['asr']!.s, 120, 40) ?? flex(deep(1), cursor, prayers['maghrib']!.s, 90, 40);
    if (d2 != null) cursor = d2.e;
    final asrE = prayers['asr']!.e;
    final walk = flex(_P(0, 0, 'rival.blk.familyOut', IdealKind.family, detailKey: 'rival.blk.familyD'), math.max(cursor, asrE), prayers['maghrib']!.s, 90, 45);
    if (walk != null) cursor = walk.e;
    eve = math.max(cursor, asrE);
  }

  // evening
  final mgS = prayers['maghrib']!.s, mgE = prayers['maghrib']!.e, isS = prayers['isha']!.s;
  if (!trainDone) {
    final tr1 = flex(trainP!, eve, mgS, 60, 40) ?? flex(trainP, math.max(eve, mgE), isS, 60, 40) ?? flex(trainP, math.max(eve, ishaEnd), reviewStart, 60, 40);
    if (tr1 != null) eve = math.max(eve, tr1.e);
  }
  final fam = flex(_P(0, 0, 'rival.blk.family', IdealKind.family, detailKey: 'rival.blk.familyD'), math.max(eve, mgE), reviewStart, 60, 30);
  if (fam != null) eve = fam.e;
  final focusKey = switch (focus) {
    'business' => 'rival.blk.business',
    'learning' => 'rival.blk.learning',
    _ => 'rival.blk.career',
  };
  final fTask = task(isWork ? 1 : 2);
  flex(_P(0, 0, fTask.isEmpty ? '${focusKey}0' : focusKey, IdealKind.deepWork, args: {'task': fTask}, detailKey: 'rival.blk.focusD'), math.max(eve, mgE), reviewStart, 75, 30);

  // ───────── 5. fill the gaps so the day is continuous ─────────
  for (final (a, b) in gaps(0, 1440)) {
    if (b - a >= 10) placed.add(_P(a, b, 'rival.blk.buffer', IdealKind.rest, detailKey: 'rival.blk.bufferD'));
  }

  placed.sort((a, b) => a.s.compareTo(b.s));
  return [
    for (final p in placed)
      IdealBlock(
        start: mid.add(Duration(minutes: p.s)),
        end: mid.add(Duration(minutes: p.e)),
        key: p.key,
        title: p.rawTitle ?? T(p.key, p.args),
        kind: p.kind,
        detail: p.rawTitle != null ? p.rawDetail : (p.detailKey.isEmpty ? '' : T(p.detailKey, p.detailArgs)),
        slot: p.slot,
        fixed: p.fixed,
      ),
  ];
}

String _hm(int min) {
  final m = ((min % 1440) + 1440) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
