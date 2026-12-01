/// Date helpers (no intl dependency). Days are keyed as 'yyyy-MM-dd'.
library;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime today() => dateOnly(DateTime.now());

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDayKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Monday-based start of week.
DateTime startOfWeek(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));
DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);
int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute, d.second);

Iterable<DateTime> daysBetween(DateTime from, DateTime to) sync* {
  var d = dateOnly(from);
  final end = dateOnly(to);
  while (!d.isAfter(end)) {
    yield d;
    d = DateTime(d.year, d.month, d.day + 1);
  }
}

String two(int n) => n.toString().padLeft(2, '0');
String hm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

/// "1h 05m", "42m", "35s"
String fmtDuration(Duration d, {bool seconds = false}) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  if (h > 0) return '${h}h ${two(m)}m';
  if (m > 0) return seconds ? '${m}m ${two(s)}s' : '${m}m';
  return '${s}s';
}

/// "01:23:45" or "23:45"
String clock(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monthsFr = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
const _daysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _daysFr = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];

String monthName(int m, String lang, {bool short = false}) {
  final n = (lang == 'fr' ? _monthsFr : _monthsEn)[m - 1];
  return short ? (n.length > 4 ? n.substring(0, 3) : n) : n;
}

String weekdayName(int wd, String lang, {bool short = false}) {
  final n = (lang == 'fr' ? _daysFr : _daysEn)[wd - 1];
  return short ? n.substring(0, 3) : n;
}

/// "Tuesday 10 November"
String longDate(DateTime d, String lang) => lang == 'fr'
    ? '${weekdayName(d.weekday, lang)} ${d.day} ${monthName(d.month, lang)}'
    : '${weekdayName(d.weekday, lang)} ${d.day} ${monthName(d.month, lang)}';

/// "10 Nov"
String shortDate(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang, short: true)}';

/// "today", "yesterday", "in 3 days", "2 days ago"
String relativeDay(DateTime d, String lang) {
  final diff = dateOnly(d).difference(today()).inDays;
  final fr = lang == 'fr';
  if (diff == 0) return fr ? "aujourd'hui" : 'today';
  if (diff == 1) return fr ? 'demain' : 'tomorrow';
  if (diff == -1) return fr ? 'hier' : 'yesterday';
  if (diff > 0) return fr ? 'dans $diff j' : 'in $diff days';
  return fr ? 'il y a ${-diff} j' : '${-diff} days ago';
}
