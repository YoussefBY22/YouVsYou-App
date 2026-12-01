import 'dart:math' as math;

import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';

PrayerSlot slotOf(Salah s) => PrayerSlot.values.firstWhere((p) => p.name == s.name);

String salahLabel(Salah s, DateTime day) =>
    (s == Salah.dhuhr && day.weekday == DateTime.friday) ? t('prayer.jumuah') : t('prayer.${s.name}');

String markLabel(PrayerMark m) => t('prayer.mark.${m.name}');

Color markColor(NzColors c, PrayerMark m) => switch (m) {
      PrayerMark.onTime => c.success,
      PrayerMark.jamaah => c.accent,
      PrayerMark.late => c.bronze,
      PrayerMark.missed => c.danger,
      PrayerMark.qada => c.info,
      PrayerMark.none => c.textFaint,
    };

IconData markIcon(PrayerMark m) => switch (m) {
      PrayerMark.onTime => Icons.check_rounded,
      PrayerMark.jamaah => Icons.mosque_rounded,
      PrayerMark.late => Icons.schedule_rounded,
      PrayerMark.missed => Icons.close_rounded,
      PrayerMark.qada => Icons.history_rounded,
      PrayerMark.none => Icons.circle_outlined,
    };

const markChoices = [PrayerMark.onTime, PrayerMark.jamaah, PrayerMark.late, PrayerMark.missed, PrayerMark.qada];

/// Cardinal / intercardinal label of a bearing ("ESE").
String compassLabel(double deg) {
  const names = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'];
  return names[((deg % 360) / 22.5).round() % 16];
}

/// Aggregated consistency numbers for the stats panels.
class PrayerStats {
  final double onTimePct, jamaahPct;
  final int streak;
  final Map<Salah, double> perPrayer; // share of days prayed (any valid mark)
  final List<double> weekOnTime; // last 7 days, oldest first
  final List<String> weekLabels;
  final double mosquePct; // share of prayed prayers done at the mosque
  final int mosqueN, homeN, otherN; // prayed prayers by place (other = work, custom, unknown)
  const PrayerStats(this.onTimePct, this.jamaahPct, this.streak, this.perPrayer, this.weekOnTime, this.weekLabels,
      {this.mosquePct = 0, this.mosqueN = 0, this.homeN = 0, this.otherN = 0});

  Salah? get mostMissed {
    Salah? worst;
    var v = 2.0;
    for (final e in perPrayer.entries) {
      if (e.value < v) {
        v = e.value;
        worst = e.key;
      }
    }
    return v >= 1 ? null : worst;
  }

  static PrayerStats compute(AppState app, {int days = 30}) {
    final now = DateTime.now();
    final todayTimes = app.prayerCalc.compute(now);
    final possible = {for (final s in Salah.values) s: 0};
    final prayed = {for (final s in Salah.values) s: 0};
    var onTime = 0, jamaah = 0, total = 0, mosqueN = 0, homeN = 0, otherN = 0;
    final t0 = today();
    for (var i = 0; i < days; i++) {
      final d = addDays(t0, -i);
      final pd = app.prayerDay(d);
      for (final s in Salah.values) {
        if (i == 0 && todayTimes[slotOf(s)].isAfter(now)) continue;
        possible[s] = possible[s]! + 1;
        total++;
        if (pd.prayed(s)) {
          prayed[s] = prayed[s]! + 1;
          final pl = pd.place(s);
          if (pl == 'mosque' || pd.mark(s) == PrayerMark.jamaah) {
            mosqueN++;
          } else if (pl == 'home') {
            homeN++;
          } else {
            otherN++;
          }
        }
        final m = pd.mark(s);
        if (m == PrayerMark.onTime || m == PrayerMark.jamaah) onTime++;
        if (m == PrayerMark.jamaah) jamaah++;
      }
    }
    var streak = 0;
    for (var i = 0; i < 400; i++) {
      final full = app.prayerDay(addDays(t0, -i)).prayedCount == 5;
      if (full) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    final lang = app.settings.lang;
    return PrayerStats(
      total == 0 ? 0 : onTime / total,
      total == 0 ? 0 : jamaah / total,
      streak,
      {for (final s in Salah.values) s: possible[s]! == 0 ? 1.0 : prayed[s]! / possible[s]!},
      [for (var i = 6; i >= 0; i--) app.prayerDay(addDays(t0, -i)).onTimeCount.toDouble()],
      [for (var i = 6; i >= 0; i--) weekdayName(addDays(t0, -i).weekday, lang, short: true)],
      mosquePct: (mosqueN + homeN + otherN) == 0 ? 0 : mosqueN / (mosqueN + homeN + otherN),
      mosqueN: mosqueN,
      homeN: homeN,
      otherN: otherN,
    );
  }
}

double degToRad(double d) => d * math.pi / 180;
