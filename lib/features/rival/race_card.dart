import '../tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'ideal_race.dart';

/// You vs the best version, in XP since the first day: it did every goal, every day.
class RaceCard extends StatelessWidget {
  /// On the amber home hero (black ink) instead of a normal panel.
  final bool onAccent;
  const RaceCard({super.key, this.onAccent = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final r = idealRace(app);
    final ink = onAccent ? Colors.black : c.text;
    final muted = onAccent ? Colors.black.withValues(alpha: 0.62) : c.textMuted;
    final track = onAccent ? Colors.black.withValues(alpha: 0.14) : c.panelAlt;

    Widget bar(String label, int v, double frac, Color color) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            SizedBox(width: 64, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: muted))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(children: [
                  Container(height: 8, color: track),
                  FractionallySizedBox(widthFactor: frac.clamp(0.02, 1).toDouble(), child: Container(height: 8, color: color)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 58, child: Text('$v XP', textAlign: TextAlign.right, style: NzText.smallStrong.copyWith(color: ink))),
          ]),
        );

    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(t('race.title'), style: NzText.smallStrong.copyWith(color: muted)),
      const SizedBox(height: 2),
      Text(
        r.gap <= 0 ? t('race.ahead') : t('race.behind', {'n': r.gap}),
        style: NzText.bodyStrong.copyWith(color: ink),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      bar(t('race.you'), r.you, r.ideal == 0 ? 1 : r.you / r.ideal, onAccent ? Colors.black : c.accent),
      bar(t('race.best'), r.ideal, 1, onAccent ? Colors.black.withValues(alpha: 0.45) : c.textFaint),
    ]);

    return Pressable(
      onTap: () => showRaceDetail(context),
      child: onAccent ? body : TutorialTarget(id: 'race.card', child: Panel(child: body)),
    );
  }
}

void showRaceDetail(BuildContext context) {
  final app = context.appRead;
  final r = idealRace(app);
  final lang = app.settings.lang;
  showDetail(
    context,
    title: t('race.title'),
    subtitle: t('race.since', {'d': shortDate(r.start, lang), 'n': r.days}),
    builder: (ctx) {
      final c = NzColors.of(ctx);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('race.explain'), style: NzText.small.copyWith(color: c.textMuted)),
        const SizedBox(height: Nz.s3),
        for (final line in [t('race.did.sleep', {'h': (app.settings.sleepTargetMin / 60).toStringAsFixed(1)}), t('race.did.fajr'), t('race.did.deep'), t('race.did.nap'), t('race.did.habits'), t('race.did.tasks')])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_rounded, size: 16, color: c.success),
              const SizedBox(width: 6),
              Expanded(child: Text(line, style: NzText.small.copyWith(color: c.text))),
            ]),
          ),
        const SizedBox(height: Nz.s3),
        Overline(t('race.last7')),
        const SizedBox(height: 6),
        for (final (d, y, i) in r.last7.reversed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              SizedBox(width: 90, child: Text(shortDate(d, lang), style: NzText.small.copyWith(color: c.textMuted))),
              Expanded(child: ProgressLine(value: i == 0 ? 0 : (y / i).clamp(0, 1).toDouble(), height: 6)),
              const SizedBox(width: 10),
              SizedBox(width: 92, child: Text('$y / $i XP', textAlign: TextAlign.right, style: NzText.smallStrong.copyWith(color: c.text))),
            ]),
          ),
        const SizedBox(height: Nz.s3),
        Text(t('race.total', {'y': r.you, 'i': r.ideal}), style: NzText.bodyStrong.copyWith(color: c.text)),
        const SizedBox(height: 4),
        Text(t('race.rules'), style: NzText.tiny.copyWith(color: c.textFaint)),
      ]);
    },
  );
}
