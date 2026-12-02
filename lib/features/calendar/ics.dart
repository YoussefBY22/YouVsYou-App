/// RFC 5545 export, pure Dart (no Flutter imports).
library;

import 'dart:convert';

import '../../data/models/models.dart';

String _p2(int n) => n.toString().padLeft(2, '0');
String _local(DateTime d) => '${d.year.toString().padLeft(4, '0')}${_p2(d.month)}${_p2(d.day)}T${_p2(d.hour)}${_p2(d.minute)}${_p2(d.second)}';
String _date(DateTime d) => '${d.year.toString().padLeft(4, '0')}${_p2(d.month)}${_p2(d.day)}';
String _utc(DateTime d) {
  final u = d.toUtc();
  return '${_local(u)}Z';
}

String _esc(String s) => s.replaceAll('\\', '\\\\').replaceAll(';', r'\;').replaceAll(',', '\\,').replaceAll('\r\n', '\\n').replaceAll('\n', '\\n');

/// Folds a content line at 75 octets (continuation lines start with a space).
String _fold(String line) {
  if (utf8.encode(line).length <= 75) return line;
  final out = StringBuffer();
  var bytes = 0;
  var limit = 75;
  for (final r in line.runes) {
    final ch = String.fromCharCode(r);
    final l = utf8.encode(ch).length;
    if (bytes + l > limit) {
      out.write('\r\n ');
      bytes = 1;
      limit = 75;
    }
    out.write(ch);
    bytes += l;
  }
  return out.toString();
}

const _byDay = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

String? _rrule(Recurrence r, DateTime start, DateTime until) {
  final u = 'UNTIL=${_utc(until)}';
  switch (r) {
    case Recurrence.none:
      return null;
    case Recurrence.daily:
      return 'FREQ=DAILY;$u';
    case Recurrence.weekdays:
      return 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR;$u';
    case Recurrence.weekly:
      return 'FREQ=WEEKLY;BYDAY=${_byDay[start.weekday - 1]};$u';
  }
}

/// Builds an iCalendar document with events of the next [days] days (recurring ones as RRULE)
/// and tasks that have a due date. Times use TZID=Africa/Tunis (fixed UTC+1).
String buildIcs({
  required List<CalEvent> events,
  required List<Task> tasks,
  required DateTime now,
  int days = 90,
  String calName = 'You vs You',
}) {
  final horizon = now.add(Duration(days: days));
  final stamp = _utc(now);
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Nizam//Life OS//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'X-WR-CALNAME:${_esc(calName)}',
    'X-WR-TIMEZONE:Africa/Tunis',
    'BEGIN:VTIMEZONE',
    'TZID:Africa/Tunis',
    'BEGIN:STANDARD',
    'DTSTART:19700101T000000',
    'TZOFFSETFROM:+0100',
    'TZOFFSETTO:+0100',
    'TZNAME:CET',
    'END:STANDARD',
    'END:VTIMEZONE',
  ];

  void when(String key, DateTime d, bool allDay) {
    if (allDay) {
      lines.add('$key;VALUE=DATE:${_date(d)}');
    } else {
      lines.add('$key;TZID=Africa/Tunis:${_local(d)}');
    }
  }

  for (final e in events) {
    final rec = e.recurrence != Recurrence.none;
    if (rec ? e.start.isAfter(horizon) : (e.end.isBefore(now) || e.start.isAfter(horizon))) continue;
    lines
      ..add('BEGIN:VEVENT')
      ..add('UID:${e.id}@nizam')
      ..add('DTSTAMP:$stamp')
      ..add('SUMMARY:${_esc(e.title)}');
    if (e.allDay) {
      when('DTSTART', DateTime(e.start.year, e.start.month, e.start.day), true);
      final endDay = DateTime(e.end.year, e.end.month, e.end.day).add(const Duration(days: 1));
      when('DTEND', endDay.isAfter(DateTime(e.start.year, e.start.month, e.start.day)) ? endDay : DateTime(e.start.year, e.start.month, e.start.day + 1), true);
    } else {
      when('DTSTART', e.start, false);
      when('DTEND', e.end.isAfter(e.start) ? e.end : e.start.add(const Duration(minutes: 30)), false);
    }
    final rr = _rrule(e.recurrence, e.start, horizon);
    if (rr != null) lines.add('RRULE:$rr');
    if (e.notes.trim().isNotEmpty) lines.add('DESCRIPTION:${_esc(e.notes)}');
    lines.add('CATEGORIES:${_esc(e.kind.name)},${e.area.name}');
    if (e.remindMin >= 0) {
      lines
        ..add('BEGIN:VALARM')
        ..add('ACTION:DISPLAY')
        ..add('DESCRIPTION:${_esc(e.title)}')
        ..add('TRIGGER:-PT${e.remindMin}M')
        ..add('END:VALARM');
    }
    lines.add('END:VEVENT');
  }

  for (final t in tasks) {
    final due = t.due;
    if (due == null || t.isClosed && !t.isRecurring) continue;
    if (!t.isRecurring && (due.isAfter(horizon) || DateTime(due.year, due.month, due.day).isBefore(DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30))))) continue;
    if (t.isRecurring && due.isAfter(horizon)) continue;
    lines
      ..add('BEGIN:VEVENT')
      ..add('UID:task-${t.id}@nizam')
      ..add('DTSTAMP:$stamp')
      ..add('SUMMARY:${_esc('☐ ${t.title}')}');
    if (t.hasTime) {
      when('DTSTART', due, false);
      when('DTEND', due.add(Duration(minutes: t.estimateMin > 0 ? t.estimateMin : 30)), false);
    } else {
      final d0 = DateTime(due.year, due.month, due.day);
      when('DTSTART', d0, true);
      when('DTEND', d0.add(const Duration(days: 1)), true);
    }
    final rr = _rrule(t.recurrence, due, horizon);
    if (rr != null) lines.add('RRULE:$rr');
    if (t.notes.trim().isNotEmpty) lines.add('DESCRIPTION:${_esc(t.notes)}');
    lines
      ..add('CATEGORIES:Task,${t.area.name}')
      ..add('TRANSP:TRANSPARENT')
      ..add('END:VEVENT');
  }

  lines.add('END:VCALENDAR');
  return '${lines.map(_fold).join('\r\n')}\r\n';
}
