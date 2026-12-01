import 'dart:async';

import '../../ui/kit/kit.dart';
import 'session_sheets.dart';
import 'training_logic.dart';

const _targets = [0, 60, 90, 120, 180];

String _targetLabel(int s) => s == 0 ? t('training.off') : (s >= 120 && s % 60 == 0 ? '${s ~/ 60}m' : '${s}s');

/// Full-screen live workout: total clock + giant rest stopwatch. All state lives in the session record.
class LiveSessionPage extends StatefulWidget {
  final String sessionId;
  const LiveSessionPage({super.key, required this.sessionId});
  @override
  State<LiveSessionPage> createState() => _LiveSessionPageState();
}

class _LiveSessionPageState extends State<LiveSessionPage> {
  Timer? _tick;
  DateTime? _notifiedFor;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _check();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  WorkoutSession? get _s => context.appRead.workouts.byId(widget.sessionId);

  void _check() {
    final s = _s;
    final st = s?.restStartedAt;
    if (s == null || st == null || s.restTargetSec <= 0) return;
    if (_notifiedFor == st) return;
    final el = DateTime.now().difference(st).inSeconds;
    if (el >= s.restTargetSec) {
      _notifiedFor = st;
      // do not notify for a rest that was already over long before we opened the page
      if (el <= s.restTargetSec + 5) {
        final app = context.appRead;
        app.platform.haptic();
        app.platform.showNow(t('training.restOver'), t('training.backToWork'), channel: 'training');
      }
    }
  }

  void _startRest(AppState app, WorkoutSession s) {
    s.restStartedAt = DateTime.now();
    app.workouts.save(s);
    app.platform.haptic();
  }

  void _endRest(AppState app, WorkoutSession s) {
    final st = s.restStartedAt;
    if (st == null) return;
    final sec = DateTime.now().difference(st).inSeconds;
    s.rests.add(sec);
    s.restCount++;
    s.restSec += sec;
    s.restStartedAt = null;
    app.workouts.save(s);
    app.platform.haptic();
  }

  Future<void> _finish(AppState app, WorkoutSession s) async {
    final ok = await showNzSheet<bool>(context, title: t('training.finishTitle'), builder: (_) => FinishSheet(session: s));
    if (ok == true && mounted) Navigator.of(context).maybePop();
  }

  Future<void> _discard(AppState app, WorkoutSession s) async {
    final ok = await confirm(context, t('training.discardTitle'), body: t('training.discardBody'), ok: t('common.delete'), danger: true);
    if (!ok || !mounted) return;
    app.workouts.remove(s.id);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final s = app.workouts.byId(widget.sessionId);
    if (s == null || !s.isLive) {
      return Material(color: c.canvas, child: Center(child: NzButton(label: t('common.close'), kind: BtnKind.ghost, onTap: () => Navigator.of(context).maybePop())));
    }
    final type = app.workoutTypes.byId(s.typeId);
    final color = paletteColor(type?.color ?? 0);
    final now = DateTime.now();
    final total = now.difference(s.start);
    final restSt = s.restStartedAt;
    final resting = restSt != null;
    final restEl = resting ? now.difference(restSt).inSeconds : 0;
    final target = s.restTargetSec;
    final restTotal = s.restSec + restEl;
    final activeSec = (total.inSeconds - restTotal).clamp(0, 1 << 30);
    final over = resting && target > 0 && restEl >= target;

    return Material(
      color: c.canvas,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              physics: const BouncingScrollPhysics(),
              children: [
                Row(children: [
                  NzIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 12),
                  IconTile(iconKey: type?.icon ?? 'dumbbell', color: color, size: 34),
                  const SizedBox(width: 10),
                  Expanded(child: Text(type?.name ?? t('training.workout'), style: NzText.h2.copyWith(color: c.text), overflow: TextOverflow.ellipsis)),
                  NzButton(label: t('training.discard'), kind: BtnKind.ghost, small: true, onTap: () => _discard(app, s)),
                ]),
                const SizedBox(height: 28),
                Center(child: Text(clock(total), style: NzText.number(64).copyWith(color: c.text))),
                const SizedBox(height: 4),
                Center(child: Overline(t('training.elapsed'))),
                const SizedBox(height: 28),
                Center(child: _RestButton(resting: resting, elapsed: restEl, target: target, over: over, onTap: () => resting ? _endRest(app, s) : _startRest(app, s))),
                const SizedBox(height: 24),
                Overline(t('training.restTarget')),
                const SizedBox(height: 8),
                ChoiceRow<int>(
                  values: _targets,
                  selected: target,
                  label: _targetLabel,
                  onSelect: (v) {
                    s.restTargetSec = v;
                    app.workouts.save(s);
                  },
                ),
                const SizedBox(height: 24),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(t('training.activeVsRest'), style: NzText.smallStrong.copyWith(color: c.textMuted))),
                      Text('${s.restCount + (resting ? 1 : 0)} ${t('training.sets')}', style: NzText.small.copyWith(color: c.textFaint)),
                    ]),
                    const SizedBox(height: 10),
                    PillBar(segments: [
                      PillSeg(activeSec.toDouble(), PillTone.done, label: fmtHm(Duration(seconds: activeSec))),
                      PillSeg(restTotal.toDouble(), PillTone.moving, label: fmtHm(Duration(seconds: restTotal))),
                    ]),
                    if (s.rests.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (var i = 0; i < s.rests.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                            child: Text(t('training.setChip', {'n': i + 1, 't': clock(Duration(seconds: s.rests[i]))}), style: NzText.tiny.copyWith(color: c.text)),
                          ),
                      ]),
                    ],
                  ]),
                ),
                const SizedBox(height: 20),
                NzButton(
                  label: t('training.finish'),
                  icon: Icons.flag_rounded,
                  kind: BtnKind.solid,
                  expand: true,
                  onTap: () {
                    if (resting) _endRest(app, s);
                    _finish(app, s);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestButton extends StatelessWidget {
  final bool resting, over;
  final int elapsed, target;
  final VoidCallback onTap;
  const _RestButton({required this.resting, required this.elapsed, required this.target, required this.over, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    const size = 250.0;
    final ring = resting ? (target > 0 ? elapsed / target : (elapsed % 60) / 60) : 0.0;
    return Pressable(
      scale: 0.96,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.med,
        curve: Nz.ease,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: resting ? null : c.accentGradient,
          color: resting ? c.panel : null,
          border: resting ? Border.all(color: over ? c.success : c.border, width: 1.5) : null,
          boxShadow: resting ? null : [BoxShadow(color: c.accent.withValues(alpha: 0.28), blurRadius: 40, spreadRadius: 2)],
        ),
        child: Stack(alignment: Alignment.center, children: [
          if (resting) ProgressRing(value: ring, size: size - 16, stroke: 10, showPercent: false, color: over ? c.success : null),
          AnimatedSwitcher(
            duration: Nz.fast,
            child: resting
                ? Column(key: const ValueKey('r'), mainAxisSize: MainAxisSize.min, children: [
                    Text(clock(Duration(seconds: elapsed)), style: NzText.number(58).copyWith(color: over ? c.success : c.text)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                      decoration: BoxDecoration(color: c.pillDone, borderRadius: BorderRadius.circular(Nz.rPill)),
                      child: Text(t('training.go'), style: NzText.bodyStrong.copyWith(color: c.pillDoneText)),
                    ),
                    if (target > 0) ...[
                      const SizedBox(height: 8),
                      Text('/ ${clock(Duration(seconds: target))}', style: NzText.small.copyWith(color: c.textMuted)),
                    ],
                  ])
                : Column(key: const ValueKey('i'), mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.timer_outlined, size: 44, color: Color(0xFF1A1206)),
                    const SizedBox(height: 8),
                    Text(t('training.rest'), style: NzText.h1.copyWith(color: const Color(0xFF1A1206))),
                    const SizedBox(height: 4),
                    Text(t('training.restHint'), style: NzText.small.copyWith(color: const Color(0xFF1A1206).withValues(alpha: 0.7))),
                  ]),
          ),
        ]),
      ),
    );
  }
}
