import 'dart:math' as math;

import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';
import 'prayer_logic.dart';
import 'prayer_today.dart';

/// Three glanceable numbers: % on time, % in jamaah, streak.
class PrayerKpis extends StatelessWidget {
  final PrayerStats stats;
  const PrayerKpis({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget tile(String label, Widget visual, String sub) => Expanded(
          child: Panel(
            padding: const EdgeInsets.all(Nz.s3),
            child: Column(children: [
              visual,
              const SizedBox(height: 8),
              Text(label, style: NzText.smallStrong.copyWith(color: c.text), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(sub, style: NzText.tiny.copyWith(color: c.textFaint), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        );
    return Row(children: [
      tile(t('prayer.onTimePct'), ProgressRing(value: stats.onTimePct, size: 64, stroke: 6), t('prayer.last30')),
      const SizedBox(width: Nz.s3),
      tile(t('prayer.jamaahPct'), ProgressRing(value: stats.jamaahPct, size: 64, stroke: 6, color: c.success), t('prayer.last30')),
      const SizedBox(width: Nz.s3),
      tile(
        t('prayer.streak'),
        SizedBox(
          height: 64,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
            Icon(Icons.local_fire_department_rounded, color: stats.streak > 0 ? c.accent : c.textFaint, size: 22),
            const SizedBox(width: 2),
            AnimatedNumber(value: stats.streak.toDouble(), format: (v) => '${v.round()}', style: NzText.number(36).copyWith(color: c.text)),
          ]),
        ),
        t('prayer.streakSub'),
      ),
    ]);
  }
}

/// "At the mosque" share + where the last 30 days of prayers happened.
class PrayerPlacesCard extends StatelessWidget {
  final PrayerStats stats;
  const PrayerPlacesCard({super.key, required this.stats});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Panel(
      title: t('prayer.atMosque'),
      subtitle: t('prayer.last30'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: stats.mosquePct * 100, format: (v) => '${v.round()}%', style: NzText.number(40).copyWith(color: c.text)),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t('prayer.ofPrayed'), style: NzText.small.copyWith(color: c.textMuted))),
        ]),
        const SizedBox(height: Nz.s3),
        PillBar(segments: [
          PillSeg(stats.mosqueN.toDouble(), PillTone.done, label: '${stats.mosqueN}'),
          PillSeg(stats.homeN.toDouble(), PillTone.moving, label: '${stats.homeN}'),
          PillSeg(stats.otherN.toDouble(), PillTone.waiting, label: '${stats.otherN}'),
        ]),
        const SizedBox(height: Nz.s3),
        Wrap(spacing: 14, runSpacing: 6, children: [
          for (final e in [(t('prayer.place.mosque'), c.pillDone), (t('prayer.place.home'), c.bronze), (t('prayer.place.otherAll'), c.pillIdle)])
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: e.$2, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(e.$1, style: NzText.tiny.copyWith(color: c.textMuted)),
            ]),
        ]),
      ]),
    );
  }
}

/// Consistency per prayer — shows which one slips most.
class PerPrayerBars extends StatelessWidget {
  final PrayerStats stats;
  const PerPrayerBars({super.key, required this.stats});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final worst = stats.mostMissed;
    return Panel(
      title: t('prayer.consistency'),
      subtitle: worst == null ? t('prayer.allGood') : t('prayer.mostMissed', {'name': prayerName(slotOf(worst))}),
      child: Column(children: [
        for (final s in Salah.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              SizedBox(width: 64, child: Text(prayerName(slotOf(s)), style: NzText.small.copyWith(color: c.textMuted))),
              Expanded(
                child: ProgressLine(
                  value: stats.perPrayer[s] ?? 0,
                  height: 10,
                  color: s == worst ? c.danger.withValues(alpha: 0.85) : null,
                ),
              ),
              SizedBox(width: 44, child: Text(pct(stats.perPrayer[s] ?? 0), textAlign: TextAlign.right, style: NzText.smallStrong.copyWith(color: s == worst ? c.danger : c.text))),
            ]),
          ),
      ]),
    );
  }
}

class PrayerWeekChart extends StatelessWidget {
  final PrayerStats stats;
  const PrayerWeekChart({super.key, required this.stats});
  @override
  Widget build(BuildContext context) {
    return Panel(
      title: t('prayer.thisWeek'),
      subtitle: t('prayer.thisWeekSub'),
      child: LineChart(values: stats.weekOnTime, labels: stats.weekLabels, height: 130, target: 5, fmt: (v) => v.round().toString()),
    );
  }
}

/// 5 rows × days of the month, one colored dot per mark.
class PrayerMonthGrid extends StatefulWidget {
  const PrayerMonthGrid({super.key});
  @override
  State<PrayerMonthGrid> createState() => _PrayerMonthGridState();
}

class _PrayerMonthGridState extends State<PrayerMonthGrid> {
  late DateTime _month = startOfMonth(today());

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final n = daysInMonth(_month);
    final t0 = today();
    final isCurrent = _month.year == t0.year && _month.month == t0.month;

    return Panel(
      title: t('prayer.monthTitle'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        NzIconButton(icon: Icons.chevron_left_rounded, size: 30, onTap: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
        SizedBox(
          width: 118,
          child: Text('${monthName(_month.month, app.settings.lang)} ${_month.year}', textAlign: TextAlign.center, style: NzText.smallStrong.copyWith(color: c.text)),
        ),
        NzIconButton(icon: Icons.chevron_right_rounded, size: 30, onTap: isCurrent ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, box) {
          const labelW = 52.0;
          final cell = (box.maxWidth - labelW) / n;
          final dot = (cell - 3).clamp(4.0, 13.0);
          final showAll = cell >= 17;
          Widget dayCell(int d, Widget Function(DateTime date) build) {
            final date = DateTime(_month.year, _month.month, d);
            return SizedBox(width: cell, height: math.max(dot + 8, 18), child: Center(child: build(date)));
          }

          return Column(children: [
            Row(children: [
              const SizedBox(width: labelW),
              for (var d = 1; d <= n; d++)
                SizedBox(
                  width: cell,
                  height: 14,
                  child: Pressable(
                    scale: 0.9,
                    onTap: DateTime(_month.year, _month.month, d).isAfter(t0) ? null : () => showDayMarks(context, DateTime(_month.year, _month.month, d)),
                    // two-digit days are wider than a cell on a phone: let them overflow, centred
                    child: OverflowBox(
                      maxWidth: 24,
                      child: Text(
                        showAll || d == 1 || d % 5 == 0 ? '$d' : '',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        style: NzText.tiny.copyWith(fontSize: 9.5, color: isCurrent && d == t0.day ? c.accent : c.textFaint),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            for (final s in Salah.values)
              Row(children: [
                SizedBox(width: labelW, child: Text(prayerName(slotOf(s)), style: NzText.tiny.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis)),
                for (var d = 1; d <= n; d++)
                  dayCell(d, (date) {
                    final future = date.isAfter(t0);
                    final m = app.prayerDay(date).mark(s);
                    final filled = m != PrayerMark.none;
                    final pd = app.prayerDay(date);
                    final mosque = filled && (pd.place(s) == 'mosque' || m == PrayerMark.jamaah);
                    return AnimatedContainer(
                      duration: Nz.med,
                      width: dot,
                      height: dot,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? markColor(c, m) : (future ? Colors.transparent : c.pillIdle),
                        border: mosque ? Border.all(color: c.text, width: 1.5) : (filled ? null : Border.all(color: future ? c.border : c.pillIdle)),
                      ),
                    );
                  }),
              ]),
          ]);
        }),
        const SizedBox(height: Nz.s3),
        Wrap(spacing: 14, runSpacing: 6, children: [
          for (final m in markChoices)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: markColor(c, m), shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(markLabel(m), style: NzText.tiny.copyWith(color: c.textMuted)),
            ]),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.text, width: 1.5))),
            const SizedBox(width: 5),
            Text(t('prayer.place.mosque'), style: NzText.tiny.copyWith(color: c.textMuted)),
          ]),
        ]),
      ]),
    );
  }
}

/// Qada (make-up) balance with quick −1 / +1.
class QadaCard extends StatelessWidget {
  const QadaCard({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final n = app.settings.qadaBalance;
    return Panel(
      title: t('prayer.qada'),
      subtitle: t('prayer.qadaSub'),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: n.toDouble(), format: (v) => '${v.round()}', style: NzText.number(52).copyWith(color: n > 0 ? c.accent : c.text)),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t('prayer.qadaLeft'), style: NzText.small.copyWith(color: c.textMuted))),
        ]),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Expanded(
            child: NzButton(
              label: t('prayer.qadaMinus'),
              kind: BtnKind.solid,
              icon: Icons.remove_rounded,
              expand: true,
              onTap: n > 0 ? () => app.updateSettings((s) => s.qadaBalance = math.max(0, s.qadaBalance - 1)) : null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: NzButton(
              label: t('prayer.qadaPlus'),
              kind: BtnKind.ghost,
              icon: Icons.add_rounded,
              expand: true,
              onTap: () => app.updateSettings((s) => s.qadaBalance++),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Qibla bearing with a small compass.
class QiblaCard extends StatelessWidget {
  const QiblaCard({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final deg = app.prayerCalc.qibla();
    final city = tunisiaCities[app.settings.city]?.$1 ?? app.settings.city;
    return Panel(
      child: Row(children: [
        SizedBox(
          width: 84,
          height: 84,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: deg),
            duration: Nz.slow,
            curve: Nz.ease,
            builder: (_, v, __) => CustomPaint(painter: _CompassPainter(v, c)),
          ),
        ),
        const SizedBox(width: Nz.s4),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('prayer.qibla').toUpperCase(), style: NzText.overline.copyWith(color: c.textFaint)),
            const SizedBox(height: 4),
            Text('${deg.round()}° ${compassLabel(deg)}', style: NzText.number(30).copyWith(color: c.text)),
            const SizedBox(height: 4),
            Text(t('prayer.qiblaSub', {'city': city}), style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        ),
      ]),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double deg;
  final NzColors c;
  _CompassPainter(this.deg, this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(ctr, r, Paint()..color = c.panelAlt);
    canvas.drawCircle(ctr, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = c.border);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      canvas.drawLine(ctr + Offset(math.sin(a), -math.cos(a)) * (r - 6), ctr + Offset(math.sin(a), -math.cos(a)) * (r - 1), Paint()
        ..color = i == 0 ? c.accent : c.textFaint
        ..strokeWidth = 2);
    }
    final a = degToRad(deg);
    final dir = Offset(math.sin(a), -math.cos(a));
    final perp = Offset(-dir.dy, dir.dx);
    final tip = ctr + dir * (r - 8);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((ctr + perp * 6).dx, (ctr + perp * 6).dy)
      ..lineTo((ctr - dir * 10).dx, (ctr - dir * 10).dy)
      ..lineTo((ctr - perp * 6).dx, (ctr - perp * 6).dy)
      ..close();
    canvas.drawPath(path, Paint()..shader = c.accentGradient.createShader(Offset.zero & size));
    canvas.drawCircle(ctr, 3, Paint()..color = c.panel);
  }

  @override
  bool shouldRepaint(_CompassPainter o) => o.deg != deg || o.c != c;
}
