import 'dart:async';

import '../../ui/kit/kit.dart';
import 'sleep_logic.dart';

Widget qualityStars(NzColors c, int q, {double size = 15}) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++) Icon(i <= q ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i <= q ? c.accent : c.textFaint),
    ]);

/// Asks for a quality rating (1-5). Returns 0 for skip, null when dismissed.
Future<int?> askQuality(BuildContext context) => showNzSheet<int>(context, title: t('sleep.howSlept'), maxWidth: 440, builder: (ctx) {
      final c = NzColors.of(ctx);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          for (var i = 1; i <= 5; i++)
            Expanded(
              child: Pressable(
                onTap: () => Navigator.of(ctx).pop(i),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 62,
                  decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_rounded, color: c.accent, size: 22),
                    Text('$i', style: NzText.smallStrong.copyWith(color: c.text)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        NzButton(label: t('sleep.skip'), kind: BtnKind.ghost, onTap: () => Navigator.of(ctx).pop(0)),
      ]);
    });

/// Hero: "Going to sleep" button, or live "Asleep for 6h 12m" + "I'm awake".
class SleepHero extends StatefulWidget {
  const SleepHero({super.key});
  @override
  State<SleepHero> createState() => _SleepHeroState();
}

class _SleepHeroState extends State<SleepHero> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    const ink = Color(0xFF1A1206);
    final open = app.openSleep;
    final asleep = open != null;
    return AnimatedContainer(
      duration: Nz.med,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.r4 + 4)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(asleep ? Icons.bedtime_rounded : Icons.nightlight_round, color: ink, size: 20),
          const SizedBox(width: 8),
          Text(asleep ? t('sleep.sleeping') : t('sleep.tonight'), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.75))),
        ]),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: Nz.fast,
          child: Text(
            asleep ? t('sleep.asleepFor', {'d': fmtMinutes(open.duration.inMinutes)}) : t('sleep.target', {'d': fmtMinutes(app.settings.sleepTargetMin), 'b': app.settings.sleepGoal}),
            key: ValueKey(asleep),
            style: asleep ? NzText.display.copyWith(color: ink) : NzText.h2.copyWith(color: ink),
          ),
        ),
        if (asleep) ...[
          const SizedBox(height: 4),
          Text(t('sleep.sinceAt', {'t': hm(open.bed)}), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.7))),
        ],
        const SizedBox(height: 18),
        Pressable(
          onTap: () async {
            final a = context.appRead;
            if (!asleep) {
              a.goToBed();
              return;
            }
            final q = await askQuality(context);
            if (q == null) return;
            a.wakeUp(quality: q);
          },
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(asleep ? Icons.wb_sunny_rounded : Icons.bedtime_rounded, color: c.accent, size: 20),
              const SizedBox(width: 10),
              Text(asleep ? t('sleep.awake') : t('sleep.goingToSleep'), style: NzText.h3.copyWith(color: c.accent)),
            ]),
          ),
        ),
      ]),
    );
  }
}
