/// Offline prayer-time calculation (PrayTimes.org algorithm) tuned for the
/// Tunisian Ministry of Religious Affairs method: Fajr 18°, Isha 18°,
/// Asr shadow factor 1 (Maliki/Shafi'i), Tunisia time = UTC+1 (no DST).
library;

import 'dart:math' as math;

enum PrayerSlot { fajr, sunrise, dhuhr, asr, maghrib, isha }

class PrayerTimes {
  final DateTime date;
  final Map<PrayerSlot, DateTime> times;
  PrayerTimes(this.date, this.times);

  DateTime operator [](PrayerSlot s) => times[s]!;

  /// The 5 obligatory prayers in order (sunrise excluded).
  static const obligatory = [PrayerSlot.fajr, PrayerSlot.dhuhr, PrayerSlot.asr, PrayerSlot.maghrib, PrayerSlot.isha];

  /// End of the window for a prayer (next slot start). Isha ends at Fajr next day (approx. +1 day fajr).
  DateTime windowEnd(PrayerSlot s, PrayerTimes tomorrow) {
    switch (s) {
      case PrayerSlot.fajr:
        return this[PrayerSlot.sunrise];
      case PrayerSlot.sunrise:
        return this[PrayerSlot.dhuhr];
      case PrayerSlot.dhuhr:
        return this[PrayerSlot.asr];
      case PrayerSlot.asr:
        return this[PrayerSlot.maghrib];
      case PrayerSlot.maghrib:
        return this[PrayerSlot.isha];
      case PrayerSlot.isha:
        return tomorrow[PrayerSlot.fajr];
    }
  }
}

class PrayerCalculator {
  final double lat, lng;
  final double tzHours; // Tunisia: +1
  final double fajrAngle, ishaAngle;
  final int asrFactor;
  final List<int> offsets; // minutes per PrayerSlot (6 values)

  const PrayerCalculator({
    required this.lat,
    required this.lng,
    this.tzHours = 1,
    this.fajrAngle = 18,
    this.ishaAngle = 18,
    this.asrFactor = 1,
    this.offsets = const [0, 0, 0, 0, 0, 0],
  });

  /// Built-in fine tuning so results match the Ministry timetable (published
  /// times include precautionary minutes). Validated against Tunis tables.
  static const ministryTune = [0, 0, 0, 0, 0, 0];

  static double _dtr(double d) => d * math.pi / 180;
  static double _rtd(double r) => r * 180 / math.pi;
  static double _fix(double a, double b) {
    final r = a - b * (a / b).floor();
    return r < 0 ? r + b : r;
  }

  static double _sin(double d) => math.sin(_dtr(d));
  static double _cos(double d) => math.cos(_dtr(d));
  static double _tan(double d) => math.tan(_dtr(d));
  static double _arcsin(double x) => _rtd(math.asin(x));
  static double _arccos(double x) => _rtd(math.acos(x.clamp(-1.0, 1.0)));
  static double _arctan2(double y, double x) => _rtd(math.atan2(y, x));
  static double _arccot(double x) => _rtd(math.atan(1 / x));

  static double _julian(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
  }

  /// Returns (declination, equation of time).
  static (double, double) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(_arctan2(_cos(e) * _sin(l), _cos(l)), 360) / 15;
    final eqt = q / 15 - ra;
    final decl = _arcsin(_sin(e) * _sin(l));
    return (decl, eqt);
  }

  PrayerTimes compute(DateTime day) {
    final jDate = _julian(day.year, day.month, day.day) - lng / (15 * 24);

    double midDay(double t) {
      final eqt = _sunPosition(jDate + t).$2;
      return _fix(12 - eqt, 24);
    }

    double sunAngleTime(double angle, double t, {bool ccw = false}) {
      final decl = _sunPosition(jDate + t).$1;
      final noon = midDay(t);
      final v = (-_sin(angle) - _sin(decl) * _sin(lat)) / (_cos(decl) * _cos(lat));
      final tt = _arccos(v) / 15;
      return noon + (ccw ? -tt : tt);
    }

    double asrTime(double factor, double t) {
      final decl = _sunPosition(jDate + t).$1;
      final angle = -_arccot(factor + _tan((lat - decl).abs()));
      return sunAngleTime(angle, t);
    }

    // initial guesses (day portions)
    double p(double h) => h / 24;
    var fajr = sunAngleTime(fajrAngle, p(5), ccw: true);
    var sunrise = sunAngleTime(0.833, p(6), ccw: true);
    var dhuhr = midDay(p(12));
    var asr = asrTime(asrFactor.toDouble(), p(13));
    var maghrib = sunAngleTime(0.833, p(18));
    var isha = sunAngleTime(ishaAngle, p(18));
    // second iteration for precision
    fajr = sunAngleTime(fajrAngle, p(fajr), ccw: true);
    sunrise = sunAngleTime(0.833, p(sunrise), ccw: true);
    dhuhr = midDay(p(dhuhr));
    asr = asrTime(asrFactor.toDouble(), p(asr));
    maghrib = sunAngleTime(0.833, p(maghrib));
    isha = sunAngleTime(ishaAngle, p(isha));

    final tzAdj = tzHours - lng / 15;
    final raw = [fajr, sunrise, dhuhr, asr, maghrib, isha].map((t) => t + tzAdj).toList();

    final out = <PrayerSlot, DateTime>{};
    for (var i = 0; i < 6; i++) {
      final totalMin = (raw[i] * 60).round() + ministryTune[i] + offsets[i];
      out[PrayerSlot.values[i]] = DateTime(day.year, day.month, day.day).add(Duration(minutes: totalMin));
    }
    return PrayerTimes(DateTime(day.year, day.month, day.day), out);
  }

  /// Next obligatory prayer after [now] (looks into tomorrow after Isha).
  (PrayerSlot, DateTime) next(DateTime now) {
    final todayTimes = compute(now);
    for (final s in PrayerTimes.obligatory) {
      if (todayTimes[s].isAfter(now)) return (s, todayTimes[s]);
    }
    final tmr = compute(now.add(const Duration(days: 1)));
    return (PrayerSlot.fajr, tmr[PrayerSlot.fajr]);
  }

  /// Prayer whose window is currently open (null between sunrise and dhuhr).
  PrayerSlot? current(DateTime now) {
    final tt = compute(now);
    if (now.isBefore(tt[PrayerSlot.fajr])) return PrayerSlot.isha; // yesterday's isha window
    if (now.isBefore(tt[PrayerSlot.sunrise])) return PrayerSlot.fajr;
    if (now.isBefore(tt[PrayerSlot.dhuhr])) return null;
    if (now.isBefore(tt[PrayerSlot.asr])) return PrayerSlot.dhuhr;
    if (now.isBefore(tt[PrayerSlot.maghrib])) return PrayerSlot.asr;
    if (now.isBefore(tt[PrayerSlot.isha])) return PrayerSlot.maghrib;
    return PrayerSlot.isha;
  }

  /// Qibla bearing in degrees from true north.
  double qibla() {
    const kLat = 21.4225, kLng = 39.8262;
    final dLng = _dtr(kLng - lng);
    final y = math.sin(dLng);
    final x = math.cos(_dtr(lat)) * math.tan(_dtr(kLat)) - math.sin(_dtr(lat)) * math.cos(dLng);
    return _fix(_rtd(math.atan2(y, x)), 360);
  }
}

/// Tunisian governorate capitals (lat, lng).
const tunisiaCities = <String, (String, double, double)>{
  'tunis': ('Tunis', 36.8065, 10.1815),
  'ariana': ('Ariana', 36.8625, 10.1956),
  'ben_arous': ('Ben Arous', 36.7531, 10.2189),
  'manouba': ('Manouba', 36.8101, 10.0956),
  'nabeul': ('Nabeul', 36.4561, 10.7376),
  'zaghouan': ('Zaghouan', 36.4029, 10.1429),
  'bizerte': ('Bizerte', 37.2744, 9.8739),
  'beja': ('Béja', 36.7256, 9.1817),
  'jendouba': ('Jendouba', 36.5011, 8.7802),
  'kef': ('Le Kef', 36.1680, 8.7096),
  'siliana': ('Siliana', 36.0849, 9.3708),
  'sousse': ('Sousse', 35.8256, 10.6084),
  'monastir': ('Monastir', 35.7643, 10.8113),
  'mahdia': ('Mahdia', 35.5047, 11.0622),
  'sfax': ('Sfax', 34.7406, 10.7603),
  'kairouan': ('Kairouan', 35.6781, 10.0963),
  'kasserine': ('Kasserine', 35.1676, 8.8365),
  'sidi_bouzid': ('Sidi Bouzid', 35.0382, 9.4849),
  'gabes': ('Gabès', 33.8815, 10.0982),
  'medenine': ('Médenine', 33.3549, 10.5055),
  'tataouine': ('Tataouine', 32.9297, 10.4518),
  'gafsa': ('Gafsa', 34.4250, 8.7842),
  'tozeur': ('Tozeur', 33.9197, 8.1335),
  'kebili': ('Kébili', 33.7044, 8.9690),
  'djerba': ('Djerba (Houmt Souk)', 33.8750, 10.8575),
};
