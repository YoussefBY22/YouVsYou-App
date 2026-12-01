import 'dart:async';

import '../../logic/hijri.dart';
import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';

/// Amber hero: next prayer + live countdown + current window progress.
class PrayerHero extends StatefulWidget {
  const PrayerHero({super.key});
  @override
  State<PrayerHero> createState() => _PrayerHeroState();
}

class _PrayerHeroState extends State<PrayerHero> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final calc = app.prayerCalc;
    final now = _now;
    final (nextSlot, nextAt) = calc.next(now);
    final left = nextAt.difference(now);
    final cur = calc.current(now);

    double? progress;
    String? windowText;
    if (cur != null) {
      final today = calc.compute(now);
      final tomorrow = calc.compute(addDays(now, 1));
      DateTime start, end;
      if (cur == PrayerSlot.isha && now.isBefore(today[PrayerSlot.fajr])) {
        start = calc.compute(addDays(now, -1))[PrayerSlot.isha];
        end = today[PrayerSlot.fajr];
      } else {
        start = today[cur];
        end = today.windowEnd(cur, tomorrow);
      }
      final total = end.difference(start).inSeconds;
      progress = total <= 0 ? 0 : (now.difference(start).inSeconds / total).clamp(0.0, 1.0);
      final minLeft = (end.difference(now).inSeconds / 60).ceil();
      windowText = t('prayer.leftToPray', {'n': minLeft, 'name': prayerName(cur)});
    }

    const ink = Color(0xFF1A1206);
    final hijri = HijriDate.fromGregorian(now);
    final city = tunisiaCities[app.settings.city]?.$1 ?? app.settings.city;
    final hh = two(left.inHours), mm = two(left.inMinutes % 60), ss = two(left.inSeconds % 60);

    return Container(
      padding: const EdgeInsets.all(Nz.s5),
      decoration: BoxDecoration(
        gradient: c.accentGradient,
        borderRadius: BorderRadius.circular(Nz.r4 + 4),
        boxShadow: [BoxShadow(color: c.accentDeep.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: ink.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.mosque_rounded, size: 14, color: ink),
              const SizedBox(width: 6),
              Text(t('prayer.next').toUpperCase(), style: NzText.overline.copyWith(color: ink)),
            ]),
          ),
          const Spacer(),
          Icon(Icons.place_outlined, size: 14, color: ink.withValues(alpha: 0.7)),
          const SizedBox(width: 3),
          Flexible(child: Text(city, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: ink.withValues(alpha: 0.8)))),
        ]),
        const SizedBox(height: Nz.s4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Text(
              nextSlot == PrayerSlot.dhuhr && nextAt.weekday == DateTime.friday ? t('prayer.jumuah') : prayerName(nextSlot),
              style: NzText.display.copyWith(color: ink, fontSize: 38),
            ),
          ),
          Text(hm(nextAt), style: NzText.number(26).copyWith(color: ink.withValues(alpha: 0.75))),
        ]),
        const SizedBox(height: Nz.s2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('$hh:$mm:$ss', style: NzText.number(54, w: FontWeight.w700).copyWith(color: ink, letterSpacing: -1.5)),
        ),
        const SizedBox(height: Nz.s4),
        if (progress != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Nz.rPill),
            child: SizedBox(
              height: 8,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: Nz.med,
                builder: (_, v, __) => Stack(children: [
                  Container(color: ink.withValues(alpha: 0.14)),
                  FractionallySizedBox(widthFactor: v, child: Container(color: ink.withValues(alpha: 0.85))),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(windowText!, style: NzText.smallStrong.copyWith(color: ink)),
        ] else
          Text(t('prayer.noWindow'), style: NzText.smallStrong.copyWith(color: ink.withValues(alpha: 0.8))),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Icon(Icons.nightlight_round, size: 14, color: ink.withValues(alpha: 0.7)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${hijri.day} ${t('prayer.hijriMonth.${hijri.month}')} ${hijri.year}',
              style: NzText.small.copyWith(color: ink.withValues(alpha: 0.8)),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      ]),
    );
  }
}
