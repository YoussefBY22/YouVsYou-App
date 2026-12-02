import 'dart:math' as math;

import '../../ui/kit/kit.dart';
import 'tutorial_controller.dart';
import 'tutorial_steps.dart';
import 'tutorial_target.dart';

/// Drawn once above the whole app (sheets and dialogs included): dims the screen,
/// cuts a hole around the target with a pulsing ring, and shows the explanation card.
/// Amber ring = you can touch it · grey dashed ring = information only.
class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({super.key});
  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  final ctl = TutorialController.instance;
  BuildContext? _scrolledFor;

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
  }

  void _changed() {
    // a new step (or the same step in a new run) may need its own scroll
    _scrolledFor = null;
    final on = ctl.active || ctl.finishedXp != null;
    if (on && !_pulse.isAnimating) _pulse.repeat();
    if (!on) _pulse.stop();
    setState(() {});
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ctl.finishedXp != null) return _Summary(xp: ctl.finishedXp!, onClose: ctl.closeSummary);
    final s = ctl.step;
    if (s == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        TargetHit? hit;
        for (final id in s.targets) {
          hit = TutorialTargets.find(id);
          if (hit != null) break;
        }
        final size = MediaQuery.sizeOf(context);
        // a target below (or above) the screen: scroll it into view once for this step
        // (keyed by the target found: a fallback target may show up first, the precise one a frame later)
        if (hit != null && _scrolledFor != hit.context && (hit.rect.bottom > size.height - 90 || hit.rect.top < 0)) {
          _scrolledFor = hit.context;
          final target = hit.context;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (target.mounted) Scrollable.ensureVisible(target, alignment: 0.25, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
          });
        }
        final hole = hit == null ? null : hit.rect.inflate(6);
        final pass = hole != null && s.kind != TKind.info; // touches go through the hole
        // "your turn" without a target: the whole screen stays usable, the card sits on top
        final free = hole == null && s.kind == TKind.act;
        final cardTop = free || (hole != null && hole.center.dy > size.height * 0.5);
        return Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            // dim layer (paint only)
            if (!free)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _DimPainter(hole: hole, circle: hit?.circle ?? false, t: _pulse.value, touchable: s.kind != TKind.info, color: NzColors.of(context).accent)),
                ),
              ),
            // touch blockers around the hole
            if (free)
              const SizedBox.shrink()
            else if (!pass)
              const Positioned.fill(child: AbsorbPointer())
            else ...[
              Positioned(left: 0, top: 0, right: 0, height: math.max(0, hole.top), child: const AbsorbPointer()),
              Positioned(left: 0, top: hole.bottom, right: 0, bottom: 0, child: const AbsorbPointer()),
              Positioned(left: 0, top: hole.top, width: math.max(0, hole.left), height: hole.height, child: const AbsorbPointer()),
              Positioned(left: hole.right, top: hole.top, right: 0, height: hole.height, child: const AbsorbPointer()),
              if (s.kind == TKind.tap)
                Positioned.fromRect(
                  rect: hole,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerUp: (_) => Future.delayed(const Duration(milliseconds: 350), () {
                      if (ctl.step == s) ctl.next();
                    }),
                  ),
                ),
            ],
            Positioned(
              left: 12,
              right: 12,
              top: cardTop ? MediaQuery.paddingOf(context).top + 12 : null,
              bottom: cardTop ? null : MediaQuery.paddingOf(context).bottom + 12 + (hole == null ? size.height * 0.3 : 0),
              child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: _Card(step: s, hasTarget: hole != null))),
            ),
          ]),
        );
      },
    );
  }
}

class _DimPainter extends CustomPainter {
  final Rect? hole;
  final bool circle, touchable;
  final double t;
  final Color color;
  _DimPainter({required this.hole, required this.circle, required this.t, required this.touchable, required this.color});

  RRect _shape(Rect r, double grow) {
    final g = r.inflate(grow);
    if (circle) {
      final d = math.max(g.width, g.height);
      return RRect.fromRectAndRadius(Rect.fromCenter(center: g.center, width: d, height: d), Radius.circular(d / 2));
    }
    return RRect.fromRectAndRadius(g, const Radius.circular(16));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Paint()..color = const Color(0xC8000000);
    final full = Path()..addRect(Offset.zero & size);
    if (hole == null) {
      canvas.drawPath(full, dim);
      return;
    }
    final cut = Path()..addRRect(_shape(hole!, 0));
    canvas.drawPath(Path.combine(PathOperation.difference, full, cut), dim);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = touchable ? 3 : 2
      ..color = touchable ? color : const Color(0xFFB8B8C0);
    if (touchable) {
      canvas.drawRRect(_shape(hole!, 0), ring);
      final wave = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: (1 - t) * 0.7);
      canvas.drawRRect(_shape(hole!, 2 + 12 * t), wave);
    } else {
      // dashed outline: information only
      final path = Path()..addRRect(_shape(hole!, 2));
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, math.min(d + 8, m.length)), ring);
          d += 14;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DimPainter o) => true;
}

class _Card extends StatelessWidget {
  final TStep step;
  final bool hasTarget;
  const _Card({required this.step, required this.hasTarget});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final ctl = TutorialController.instance;
    final (i, n) = ctl.moduleProgress;
    final last = ctl.index == ctl.length - 1;
    final (legendIcon, legendColor, legend) = switch (step.kind) {
      TKind.info => (Icons.visibility_outlined, c.textMuted, t('tuto.legend.info')),
      TKind.tap => (Icons.touch_app_rounded, c.accent, t('tuto.legend.tap')),
      TKind.act => (Icons.bolt_rounded, c.accent, t('tuto.legend.act')),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(Nz.r4),
        border: Border.all(color: c.accent.withValues(alpha: 0.5)),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${t('tuto.mod.${step.module}')} · $i/$n', style: NzText.tiny.copyWith(color: c.accent, fontWeight: FontWeight.w700))),
          Pressable(
            onTap: ctl.quit,
            child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 18, color: c.textMuted)),
          ),
        ]),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('tuto.${step.module}.${step.id}.t'), style: NzText.h3.copyWith(color: c.text)),
            const SizedBox(height: 6),
            Text(t('tuto.${step.module}.${step.id}.b'), style: NzText.small.copyWith(color: c.textMuted, height: 1.4)),
            if (hasTarget) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(legendIcon, size: 14, color: legendColor),
                const SizedBox(width: 6),
                Expanded(child: Text(legend, style: NzText.tiny.copyWith(color: legendColor))),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          if (ctl.index > 0) NzIconButton(icon: Icons.arrow_back_rounded, size: 34, onTap: ctl.back),
          const SizedBox(width: 4),
          Pressable(
            onTap: ctl.skipModule,
            child: Padding(padding: const EdgeInsets.all(8), child: Text(t('tuto.skipModule'), style: NzText.smallStrong.copyWith(color: c.textMuted))),
          ),
          const Spacer(),
          NzButton(
            label: step.kind == TKind.act ? t('tuto.doLater') : (last ? t('tuto.finish') : t('tuto.next')),
            small: true,
            kind: step.kind == TKind.act ? BtnKind.ghost : BtnKind.primary,
            onTap: ctl.next,
          ),
        ]),
      ]),
    );
  }
}

/// End of the tour: what was earned and how XP works.
class _Summary extends StatelessWidget {
  final int xp;
  final VoidCallback onClose;
  const _Summary({required this.xp, required this.onClose});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Material(
      color: const Color(0xC8000000),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(Nz.s5),
          decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.accent.withValues(alpha: 0.6))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.rPill)),
              child: Text(xp > 0 ? '+$xp XP' : t('tuto.noXp'), style: NzText.number(26).copyWith(color: Colors.black)),
            ),
            const SizedBox(height: Nz.s3),
            Text(t('tuto.doneTitle'), style: NzText.h2.copyWith(color: c.text), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
                xp > 0
                    ? t('tuto.doneBody', {'n': xp})
                    : (TutorialController.instance.skippedUnearned ? t('tuto.skippedNoXp') : t('tuto.doneAgain')), style: NzText.small.copyWith(color: c.textMuted), textAlign: TextAlign.center),
            const SizedBox(height: Nz.s3),
            Text(t('tuto.xpRules'), style: NzText.tiny.copyWith(color: c.textFaint, height: 1.5), textAlign: TextAlign.center),
            const SizedBox(height: Nz.s4),
            NzButton(label: t('tuto.close'), expand: true, onTap: onClose),
          ]),
        ),
      ),
    );
  }
}
