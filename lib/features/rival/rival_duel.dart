import '../../features/tutorial/tutorial_target.dart';
import 'dart:async';

import '../../ui/kit/kit.dart';
import 'ideal_day.dart';
import 'rival_metrics.dart';
import 'rival_widgets.dart';
import 'race_card.dart';

/// Tab 1 — today's duel: YOU vs IDEAL.
class DuelTab extends StatelessWidget {
  final bool wide;
  const DuelTab({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final day = today();
    final d = duel(app, day);
    final series = matchSeries(app, day.subtract(const Duration(days: 6)), day);
    final streak = matchStreakOf(app);
    final lang = app.settings.lang;
    final labels = [for (var i = 6; i >= 0; i--) weekdayName(day.subtract(Duration(days: i)).weekday, lang, short: true)];

    final rows = <Widget>[
      for (var i = 0; i < d.rows.length; i++)
        FadeIn(index: i + 2, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: StandardRow(row: d.rows[i], day: day, wide: wide))),
    ];
    final side = [
      FadeIn(index: 2, child: _TrendPanel(streak: streak, values: series, labels: labels)),
      const SizedBox(height: 12),
      FadeIn(index: 3, child: Panel(child: Text(t('rival.quote'), style: NzText.body.copyWith(color: NzColors.of(context).textMuted)))),
    ];

    final main = [
      FadeIn(child: TutorialTarget(id: 'rival.hero', child: DuelHero(match: d.match, met: d.metCount, total: d.counted.length, wide: wide))),
      const SizedBox(height: 12),
      const FadeIn(child: RaceCard()),
      const SizedBox(height: 12),
      FadeIn(index: 1, child: const LiveLine()),
      const SizedBox(height: 12),
      ...rows,
    ];
    if (!wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...main.take(3), ...side, const SizedBox(height: 12), ...main.skip(3)]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: main)),
      const SizedBox(width: 16),
      Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side)),
    ]);
  }
}

/// Split hero: YOU (graphite) | gap bar | IDEAL (the screen's one amber gradient).
class DuelHero extends StatelessWidget {
  final double match;
  final int met, total;
  final bool wide;
  const DuelHero({super.key, required this.match, required this.met, required this.total, required this.wide});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final big = wide ? 60.0 : 46.0;
    const ink = Color(0xFF1A1206);
    return SizedBox(
      height: wide ? 170 : 150,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(Nz.s4),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Overline('YOU'),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: AnimatedNumber(value: match, format: (v) => '${v.round()}%', style: NzText.number(big).copyWith(color: c.text)),
              ),
              const SizedBox(height: 4),
              Text(t('rival.metOf', {'a': met, 'b': total}), style: NzText.small.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
        SizedBox(width: 46, child: _GapBar(match: match)),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(Nz.s4),
            decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.r4)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('rival.ideal').toUpperCase(), style: NzText.overline.copyWith(color: ink.withValues(alpha: 0.7))),
              const Spacer(),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('100%', style: NzText.number(big).copyWith(color: ink))),
              const SizedBox(height: 4),
              Text(t('rival.idealSub'), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.75)), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _GapBar extends StatelessWidget {
  final double match;
  const _GapBar({required this.match});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final gap = (100 - match).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(children: [
        Text(gap <= 0 ? '=' : '−$gap', style: NzText.tiny.copyWith(color: gap <= 0 ? c.success : c.textMuted)),
        const SizedBox(height: 6),
        Expanded(
          child: Container(
            width: 8,
            decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(Nz.rPill)),
            alignment: Alignment.bottomCenter,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (match / 100).clamp(0.0, 1.0)),
              duration: Nz.slow,
              curve: Nz.ease,
              builder: (_, v, __) => FractionallySizedBox(
                heightFactor: v,
                child: Container(decoration: BoxDecoration(color: c.pillDone, borderRadius: BorderRadius.circular(Nz.rPill))),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// "Ideal you right now: Deep work — Supabase sync · 42 min left" vs "You: …". Refreshes every minute.
class LiveLine extends StatefulWidget {
  const LiveLine({super.key});
  @override
  State<LiveLine> createState() => _LiveLineState();
}

class _LiveLineState extends State<LiveLine> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final now = DateTime.now();
    final plan = idealPlan(app, today(), tr: t);
    final b = blockAt(plan, now);
    final yours = currentRealActivity(app, now);
    final left = b == null ? 0 : b.end.difference(now).inMinutes;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(icon: b == null ? Icons.bedtime_outlined : Icons.bolt_rounded, color: b == null ? c.textMuted : kindColor(b.kind), size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              b == null ? t('rival.liveNone') : t('rival.liveIdeal', {'title': b.title, 'n': left}),
              style: NzText.bodyStrong.copyWith(color: c.text),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Pressable(
          onTap: yours == null ? () => Nav.goTo(context, Section.calendar) : null,
          child: Row(children: [
            IconTile(icon: yours == null ? Icons.edit_calendar_outlined : Icons.person_rounded, color: c.pillDone, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                yours == null ? t('rival.liveYouNone') : t('rival.liveYou', {'title': yours}),
                style: NzText.body.copyWith(color: c.textMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _TrendPanel extends StatelessWidget {
  final int streak;
  final List<double> values;
  final List<String> labels;
  const _TrendPanel({required this.streak, required this.values, required this.labels});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Panel(
      title: t('rival.trend'),
      subtitle: t('rival.trendSub'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: streak.toDouble(), format: (v) => '${v.round()}', style: NzText.number(44).copyWith(color: c.text)),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t('rival.streakDays'), style: NzText.small.copyWith(color: c.textMuted))),
        ]),
        const SizedBox(height: 12),
        LineChart(values: values, labels: labels, height: 130, target: 80, fmt: (v) => '${v.round()}'),
      ]),
    );
  }
}

/// One standard of the duel: icon, your value vs target, score bar, quick input.
class StandardRow extends StatelessWidget {
  final DuelRow row;
  final DateTime day;
  final bool wide;
  const StandardRow({super.key, required this.row, required this.day, required this.wide});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final s = row.standard;
    final col = row.applies ? scoreColor(c, row.score) : c.textFaint;
    final manual = isManualMetric(s.metric) || ((s.metric == 'wake_time' || s.metric == 'sleep_min') && row.actual == null);
    final input = manual && row.applies ? MetricInput(standard: s, day: day, value: row.actual) : null;
    final head = Row(children: [
      IconTile(iconKey: s.icon, color: col, size: 38),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(standardTitle(s), style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          if (!row.applies)
            Text(t('rival.notToday'), style: NzText.small.copyWith(color: c.textFaint))
          else
            Text.rich(TextSpan(children: [
              TextSpan(text: fmtValue(s, row.actual), style: NzText.smallStrong.copyWith(color: c.text)),
              TextSpan(text: '  ·  ${fmtTarget(s)}', style: NzText.small.copyWith(color: c.textMuted)),
            ])),
        ]),
      ),
      if (row.applies) Text('${(row.score * 100).round()}%', style: NzText.number(20).copyWith(color: col)),
    ]);
    return Opacity(
      opacity: row.applies ? 1 : 0.55,
      child: Panel(
        padding: const EdgeInsets.fromLTRB(Nz.s4, Nz.s3, Nz.s4, Nz.s3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (wide && input != null)
            Row(children: [Expanded(child: head), const SizedBox(width: 16), input])
          else
            head,
          if (row.applies) ...[
            const SizedBox(height: 10),
            ProgressLine(value: row.score, color: col, height: 6),
          ],
          if (!wide && input != null) ...[const SizedBox(height: 10), input],
        ]),
      ),
    );
  }
}
