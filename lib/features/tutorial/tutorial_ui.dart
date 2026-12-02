import '../../ui/kit/kit.dart';
import 'tutorial_controller.dart';
import 'tutorial_steps.dart';

void startTutorial(BuildContext context, Iterable<String> modules) {
  final app = context.appRead;
  TutorialController.instance.start(app, modules, desktop: isDesktopLayout(context));
}

/// First time ever after unlocking: offer the tour (it is never imposed again).
Future<void> showTutorialWelcome(BuildContext context) {
  return showDetail(
    context,
    title: t('tuto.welcomeTitle'),
    builder: (ctx) {
      final c = NzColors.of(ctx);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('tuto.welcomeBody'), style: NzText.body.copyWith(color: c.textMuted, height: 1.45)),
        const SizedBox(height: Nz.s3),
        Text(t('tuto.welcomeXp', {'m': xpPerModule, 'a': xpWholeTour}), style: NzText.smallStrong.copyWith(color: c.accent)),
        const SizedBox(height: Nz.s4),
        NzButton(
          label: t('tuto.seeAll'),
          icon: Icons.play_arrow_rounded,
          expand: true,
          onTap: () {
            Navigator.pop(ctx);
            startTutorial(context, tutorialModules);
          },
        ),
        const SizedBox(height: 8),
        NzButton(
          label: t('tuto.choose'),
          kind: BtnKind.solid,
          expand: true,
          onTap: () {
            Navigator.pop(ctx);
            showTutorialPicker(context);
          },
        ),
        const SizedBox(height: 8),
        NzButton(label: t('tuto.later'), kind: BtnKind.ghost, expand: true, onTap: () => Navigator.pop(ctx)),
      ]);
    },
  );
}

/// Pick the modules to see (done ones carry a green check).
Future<void> showTutorialPicker(BuildContext context) {
  final picked = <String>{...tutorialModules};
  final desktop = isDesktopLayout(context);
  return showNzSheet(
    context,
    title: t('tuto.pickTitle'),
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      final c = NzColors.of(ctx);
      final done = ctx.app.settings.tutorialDone;
      return Padding(
        padding: const EdgeInsets.fromLTRB(Nz.s5, 0, Nz.s5, Nz.s5),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final m in tutorialModules)
            Pressable(
              onTap: () => set(() => picked.contains(m) ? picked.remove(m) : picked.add(m)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Icon(picked.contains(m) ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: picked.contains(m) ? c.accent : c.textFaint),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('tuto.mod.$m'), style: NzText.bodyStrong.copyWith(color: c.text)),
                      Text(t('tuto.steps', {'n': stepCount(m, desktop: desktop)}), style: NzText.tiny.copyWith(color: c.textFaint)),
                    ]),
                  ),
                  if (done.contains(m)) Icon(Icons.check_circle_rounded, size: 18, color: c.success) else Text('+$xpPerModule XP', style: NzText.tiny.copyWith(color: c.accent)),
                ]),
              ),
            ),
          const SizedBox(height: Nz.s3),
          NzButton(
            label: t('tuto.start'),
            icon: Icons.play_arrow_rounded,
            expand: true,
            onTap: picked.isEmpty
                ? null
                : () {
                    Navigator.pop(ctx);
                    startTutorial(context, picked);
                  },
          ),
        ]),
      );
    }),
  );
}

/// Account › Tutorial.
class TutorialSection extends StatelessWidget {
  const TutorialSection({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final done = app.settings.tutorialDone;
    final count = tutorialModules.where(done.contains).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t('tuto.sectionBody', {'d': count, 'n': tutorialModules.length}), style: NzText.small.copyWith(color: c.textMuted)),
      const SizedBox(height: Nz.s3),
      Wrap(spacing: 8, runSpacing: 8, children: [
        NzButton(label: t('tuto.seeAll'), icon: Icons.play_arrow_rounded, small: true, onTap: () => startTutorial(context, tutorialModules)),
        NzButton(label: t('tuto.choose'), kind: BtnKind.ghost, small: true, onTap: () => showTutorialPicker(context)),
      ]),
      const SizedBox(height: Nz.s3),
      for (final m in tutorialModules)
        Pressable(
          onTap: () => startTutorial(context, [m]),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(children: [
              Icon(done.contains(m) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: done.contains(m) ? c.success : c.textFaint),
              const SizedBox(width: 12),
              Expanded(child: Text(t('tuto.mod.$m'), style: NzText.bodyStrong.copyWith(color: c.text))),
              Icon(Icons.play_circle_outline_rounded, size: 20, color: c.accent),
            ]),
          ),
        ),
      const SizedBox(height: Nz.s2),
      Text(t('tuto.xpRules'), style: NzText.tiny.copyWith(color: c.textFaint, height: 1.5)),
    ]);
  }
}
