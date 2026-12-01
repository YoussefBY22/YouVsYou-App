import '../../ui/kit/kit.dart';
import 'sleep_editor.dart';
import 'sleep_logic.dart';
import 'sleep_widgets.dart';

/// Entry point of the Sleep section. Mobile and desktop designs live in separate widgets.
class SleepPage extends StatelessWidget {
  const SleepPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const SleepMobileView(),
        desktop: (_) => const SleepDesktopView(),
      );
}

String _subtitle(AppState app) {
  final avg = avgSleepMin(app.sleep.all, 7);
  return avg == 0 ? t('sleep.noAvg') : t('sleep.subtitle', {'d': fmtMinutes(avg)});
}

class SleepMobileView extends StatelessWidget {
  const SleepMobileView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return MobileScroll(children: [
      MobileHeader(title: t('nav.sleep'), subtitle: _subtitle(app)),
      const FadeIn(child: SleepHero()),
      const SizedBox(height: 12),
      const FadeIn(index: 1, child: LastNightPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 2, child: NightsChartPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 3, child: SleepStatsPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 4, child: SleepLogPanel()),
      const SizedBox(height: 12),
      const _Tip(),
    ]);
  }
}

class SleepDesktopView extends StatelessWidget {
  const SleepDesktopView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.sleep'),
        subtitle: _subtitle(app),
        actions: [NzButton(label: t('sleep.addNight'), icon: Icons.add_rounded, kind: BtnKind.ghost, onTap: () => showSleepEditor(context))],
      ),
      const SizedBox(height: 20),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 3,
          child: Column(children: const [
            FadeIn(child: SleepHero()),
            SizedBox(height: 16),
            FadeIn(index: 1, child: NightsChartPanel()),
            SizedBox(height: 16),
            FadeIn(index: 2, child: SleepStatsPanel()),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(children: const [
            FadeIn(index: 1, child: LastNightPanel()),
            SizedBox(height: 16),
            FadeIn(index: 2, child: SleepLogPanel()),
            SizedBox(height: 16),
            _Tip(),
          ]),
        ),
      ]),
    ]);
  }
}

class _Tip extends StatelessWidget {
  const _Tip();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.lightbulb_outline_rounded, size: 14, color: c.textFaint),
      const SizedBox(width: 6),
      Flexible(child: Text(t('sleep.tip'), style: NzText.tiny.copyWith(color: c.textFaint), textAlign: TextAlign.center)),
    ]);
  }
}

class LastNightPanel extends StatelessWidget {
  const LastNightPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final logs = closedLogs(app.sleep.all);
    final target = app.settings.sleepTargetMin;
    if (logs.isEmpty) {
      return Panel(title: t('sleep.lastNight'), child: Text(t('sleep.noLogs'), style: NzText.small.copyWith(color: c.textMuted)));
    }
    final l = logs.first;
    final mins = l.duration.inMinutes;
    final diff = mins - target;
    return Panel(
      title: t('sleep.lastNight'),
      trailing: l.quality > 0 ? qualityStars(c, l.quality) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: mins.toDouble(), format: (v) => fmtMinutes(v), style: NzText.number(40).copyWith(color: c.text)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(diff >= 0 ? '+${fmtMinutes(diff)}' : '-${fmtMinutes(diff)}', style: NzText.smallStrong.copyWith(color: diff >= -30 ? c.success : c.danger)),
          ),
        ]),
        const SizedBox(height: 10),
        ProgressLine(value: mins / target, height: 8),
        const SizedBox(height: 6),
        Text(t('sleep.vsTarget', {'d': fmtMinutes(target)}), style: NzText.tiny.copyWith(color: c.textFaint)),
        const SizedBox(height: 14),
        Row(children: [
          Icon(Icons.bedtime_outlined, size: 16, color: c.textMuted),
          const SizedBox(width: 6),
          Text(hm(l.bed), style: NzText.bodyStrong.copyWith(color: c.text)),
          const SizedBox(width: 10),
          Icon(Icons.arrow_forward_rounded, size: 14, color: c.textFaint),
          const SizedBox(width: 10),
          Icon(Icons.wb_sunny_outlined, size: 16, color: c.textMuted),
          const SizedBox(width: 6),
          Text(hm(l.wake!), style: NzText.bodyStrong.copyWith(color: c.text)),
        ]),
      ]),
    );
  }
}

class NightsChartPanel extends StatelessWidget {
  const NightsChartPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final nights = nightTotals(app.sleep.all, 14);
    return Panel(
      title: t('sleep.last14'),
      subtitle: t('sleep.targetText', {'d': fmtMinutes(app.settings.sleepTargetMin)}),
      child: nights.isEmpty
          ? Text(t('sleep.noLogs'), style: NzText.small.copyWith(color: c.textMuted))
          : BarChart(
              values: [for (final n in nights) n.$2 / 60],
              labels: [for (final n in nights) '${n.$1.day}'],
              highlight: nights.length - 1,
              height: 170,
              valueLabel: (v) => fmtMinutes(v * 60),
            ),
    );
  }
}

class SleepStatsPanel extends StatelessWidget {
  const SleepStatsPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final week = recentLogs(app.sleep.all, 14);
    final beds = [for (final l in week) minuteOfDay(l.bed)];
    final wakes = [for (final l in week) minuteOfDay(l.wake!)];
    final avg = avgSleepMin(app.sleep.all, 7);
    final score = consistencyScore(beds);
    final debt = weeklySleepDebt(app.sleep.all, app.settings.sleepTargetMin);
    Widget tile(String label, String value, {Color? vc}) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: NzText.number(24).copyWith(color: vc ?? c.text)),
            const SizedBox(height: 6),
            Text(label, style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        );
    return Panel(
      title: t('sleep.stats'),
      child: LayoutBuilder(builder: (_, box) {
        final cols = box.maxWidth > 520 ? 3 : 2;
        final w = (box.maxWidth - 10 * (cols - 1)) / cols;
        final tiles = [
          tile(t('sleep.avg7'), avg == 0 ? '-' : fmtMinutes(avg)),
          tile(t('sleep.avgBed'), beds.isEmpty ? '-' : fmtMod(circularMeanMinutes(beds))),
          tile(t('sleep.avgWake'), wakes.isEmpty ? '-' : fmtMod(circularMeanMinutes(wakes))),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
            child: Row(children: [
              ProgressRing(value: score / 100, size: 46, stroke: 5, center: Text('$score', style: NzText.smallStrong.copyWith(color: c.text))),
              const SizedBox(width: 10),
              Expanded(child: Text(t('sleep.consistency'), style: NzText.small.copyWith(color: c.textMuted))),
            ]),
          ),
          tile(t('sleep.debt'), debt == 0 ? '0m' : fmtMinutes(debt), vc: debt > 120 ? c.danger : null),
        ];
        return Wrap(spacing: 10, runSpacing: 10, children: [for (final x in tiles) SizedBox(width: w, child: x)]);
      }),
    );
  }
}

class SleepLogPanel extends StatelessWidget {
  const SleepLogPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final logs = closedLogs(app.sleep.all);
    final lang = I18n.lang;
    return Panel(
      title: t('sleep.log'),
      trailing: NzButton(label: t('sleep.addNight'), icon: Icons.add_rounded, kind: BtnKind.ghost, small: true, onTap: () => showSleepEditor(context)),
      child: logs.isEmpty
          ? Text(t('sleep.noLogs'), style: NzText.small.copyWith(color: c.textMuted))
          : Column(children: [
              for (final l in logs.take(14))
                Pressable(
                  scale: 0.985,
                  onTap: () => showSleepEditor(context, log: l),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      SizedBox(width: 62, child: Text(shortDate(l.nightOf, lang), style: NzText.small.copyWith(color: c.textMuted))),
                      Expanded(child: Text('${hm(l.bed)} → ${hm(l.wake!)}', style: NzText.small.copyWith(color: c.text))),
                      if (l.quality > 0) ...[qualityStars(c, l.quality, size: 12), const SizedBox(width: 10)],
                      Text(fmtMinutes(l.duration.inMinutes), style: NzText.smallStrong.copyWith(color: c.text)),
                    ]),
                  ),
                ),
            ]),
    );
  }
}
