/// Tabular Islamic calendar (Kuwaiti algorithm). ±1 day vs. moon sighting —
/// the user can shift it in settings via [adjustDays].
class HijriDate {
  final int year, month, day;
  const HijriDate(this.year, this.month, this.day);

  static const monthsEn = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula', 'Jumada al-Akhira',
    'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhu al-Qadah', 'Dhu al-Hijjah',
  ];

  String get monthName => monthsEn[month - 1];
  @override
  String toString() => '$day $monthName $year';

  factory HijriDate.fromGregorian(DateTime g, {int adjustDays = 0}) {
    final d0 = DateTime.utc(g.year, g.month, g.day).add(Duration(days: adjustDays));
    var y = d0.year, m = d0.month;
    final d = d0.day;
    if (m < 3) {
      y -= 1;
      m += 12;
    }
    var a = (y / 100).floor();
    var b = 2 - a + (a / 4).floor();
    if (y < 1583) b = 0;
    if (y == 1582) {
      if (m > 10) b = -10;
      if (m == 10) {
        b = 0;
        if (d > 4) b = -10;
      }
    }
    final jd = (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524;
    const iyear = 10631.0 / 30.0;
    const epochAstro = 1948084;
    const shift1 = 8.01 / 60.0;
    var z = jd - epochAstro;
    final cyc = (z / 10631.0).floor();
    z = z - 10631 * cyc;
    final j = ((z - shift1) / iyear).floor();
    final iy = 30 * cyc + j;
    z = z - (j * iyear + shift1).floor();
    var im = ((z + 28.5001) / 29.5).floor();
    if (im == 13) im = 12;
    final id = z - (29.5001 * im - 29).floor();
    return HijriDate(iy, im, id);
  }
}
