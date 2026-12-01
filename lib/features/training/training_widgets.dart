import 'dart:async';

import '../../ui/kit/kit.dart';
import 'session_sheets.dart';
import 'training_logic.dart';
import 'workout_launcher.dart';

/// Live label "Resume · 34:12" that ticks every second while a workout is running.
class LiveClockText extends StatefulWidget {
  final WorkoutSession session;
  final TextStyle style;
  final String Function(String clock)? wrap;
  const LiveClockText({super.key, required this.session, required this.style, this.wrap});
  @override
  State<LiveClockText> createState() => _LiveClockTextState();
}

class _LiveClockTextState extends State<LiveClockText> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = clock(widget.session.duration);
    return Text(widget.wrap?.call(c) ?? c, style: widget.style);
  }
}

String startLabelFor(WorkoutSession? live) => live == null ? t('training.start') : t('training.resume', {'t': clock(live.duration)});

class StartButton extends StatelessWidget {
  const StartButton({super.key});
  @override
  Widget build(BuildContext context) {
    final live = context.app.liveWorkout;
    return NzButton(
      label: live == null ? t('training.start') : t('training.resume', {'t': clock(live.duration)}),
      icon: live == null ? Icons.play_arrow_rounded : Icons.timer_rounded,
      onTap: () => openWorkoutLauncher(context),
    );
  }
}

/// Mobile hero: the one amber gradient element of the screen.
class StartHero extends StatelessWidget {
  const StartHero({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final live = app.liveWorkout;
    const ink = Color(0xFF1A1206);
    final type = live == null ? null : app.workoutTypes.byId(live.typeId);
    return Pressable(
      onTap: () => openWorkoutLauncher(context),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.r4 + 4)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(live == null ? t('training.readyQ') : (type?.name ?? t('training.workout')), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.7))),
              const SizedBox(height: 6),
              if (live == null)
                Text(t('training.start'), style: NzText.h1.copyWith(color: ink))
              else
                LiveClockText(session: live, style: NzText.number(40).copyWith(color: ink)),
              const SizedBox(height: 4),
              Text(live == null ? t('training.heroHint') : t('training.resumeHint'), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.7))),
            ]),
          ),
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
            child: Icon(live == null ? Icons.play_arrow_rounded : Icons.timer_rounded, color: c.accent, size: 30),
          ),
        ]),
      ),
    );
  }
}

Widget _bigStat(NzColors c, String value, String label) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: NzText.number(26).copyWith(color: c.text)),
        const SizedBox(height: 4),
        Text(label, style: NzText.small.copyWith(color: c.textMuted)),
      ]),
    );

class ThisWeekPanel extends StatelessWidget {
  const ThisWeekPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final w = weekSummary(context.app.workouts.all, startOfWeek(today()));
    return Panel(
      title: t('training.thisWeek'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _bigStat(c, '${w.sessions}', t('training.sessions')),
          _bigStat(c, fmtHm(w.total), t('training.totalTime')),
          _bigStat(c, fmtHm(Duration(seconds: w.activeSec)), t('training.active')),
        ]),
        const SizedBox(height: 16),
        PillBar(segments: [
          PillSeg(w.activeSec.toDouble(), PillTone.done, label: t('training.active')),
          PillSeg(w.restSec.toDouble(), PillTone.moving, label: t('training.restWord')),
        ]),
      ]),
    );
  }
}

class StreakPanel extends StatelessWidget {
  const StreakPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final n = trainingWeekStreak(context.app.workouts.all);
    return Panel(
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(Icons.local_fire_department_rounded, color: c.accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('training.weeklyStreak'), style: NzText.small.copyWith(color: c.textMuted)),
            AnimatedNumber(value: n.toDouble(), format: (v) => t('training.weeksN', {'n': v.round()}), style: NzText.number(26).copyWith(color: c.text)),
          ]),
        ),
      ]),
    );
  }
}

class AvgRestPanel extends StatelessWidget {
  const AvgRestPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final avg = avgRestSec(context.app.workouts.all);
    return Panel(
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: c.pillIdle, shape: BoxShape.circle),
          child: Icon(Icons.timer_outlined, color: c.textMuted),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('training.avgRestSet'), style: NzText.small.copyWith(color: c.textMuted)),
            Text(avg == 0 ? '-' : fmtClockSec(avg.round()), style: NzText.number(26).copyWith(color: c.text)),
          ]),
        ),
      ]),
    );
  }
}

class ActivityPanel extends StatelessWidget {
  const ActivityPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final cells = activityCells(context.app.workouts.all, 17);
    return Panel(
      title: t('training.activity'),
      subtitle: t('training.last17'),
      child: LayoutBuilder(builder: (_, box) {
        const gap = 3.0;
        final cell = ((box.maxWidth - gap * 16) / 17).clamp(8.0, 22.0);
        return Align(alignment: Alignment.centerLeft, child: HeatGrid(cells: cells, cell: cell, gap: gap, color: c.accent));
      }),
    );
  }
}

class TypeMinutesPanel extends StatelessWidget {
  const TypeMinutesPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final m = minutesByType(app.workouts.all, 30);
    final entries = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxV = entries.isEmpty ? 1 : entries.first.value;
    return Panel(
      title: t('training.byType'),
      subtitle: t('training.last30'),
      child: entries.isEmpty
          ? Text(t('training.noData'), style: NzText.small.copyWith(color: c.textMuted))
          : Column(children: [
              for (final e in entries)
                Builder(builder: (_) {
                  final type = app.workoutTypes.byId(e.key);
                  final col = paletteColor(type?.color ?? 0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      IconTile(iconKey: type?.icon ?? 'dumbbell', color: col, size: 30),
                      const SizedBox(width: 10),
                      SizedBox(width: 86, child: Text(type?.name ?? '?', style: NzText.small.copyWith(color: c.text), overflow: TextOverflow.ellipsis)),
                      Expanded(child: ProgressLine(value: e.value / maxV, height: 10, color: col)),
                      const SizedBox(width: 10),
                      SizedBox(width: 52, child: Text(fmtHm(Duration(minutes: e.value)), textAlign: TextAlign.right, style: NzText.smallStrong.copyWith(color: c.text))),
                    ]),
                  );
                }),
            ]),
    );
  }
}

class WeeklyHoursPanel extends StatelessWidget {
  const WeeklyHoursPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final hours = weeklyHours(context.app.workouts.all, 8);
    final cur = startOfWeek(today());
    final labels = [for (var i = 7; i >= 0; i--) '${cur.subtract(Duration(days: 7 * i)).day}'];
    return Panel(
      title: t('training.weeklyHours'),
      subtitle: t('training.last8'),
      trailing: Text('${hours.last.toStringAsFixed(1)} h', style: NzText.number(20).copyWith(color: c.text)),
      child: LineChart(values: hours, labels: labels, height: 150, fmt: (v) => v == 0 ? '' : v.toStringAsFixed(1)),
    );
  }
}

class PrBoardPanel extends StatelessWidget {
  const PrBoardPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final best = bestRecords(app.prs.all).values.toList()..sort((a, b) => b.date.compareTo(a.date));
    final lang = I18n.lang;
    return Panel(
      title: t('training.prBoard'),
      child: best.isEmpty
          ? Text(t('training.noPr'), style: NzText.small.copyWith(color: c.textMuted))
          : Column(children: [
              for (final p in best.take(8))
                Builder(builder: (_) {
                  final h = prHistory(app.prs.all, p.exercise);
                  final imp = prImprovementPct(h);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.emoji_events_rounded, size: 17, color: c.accent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.exercise, style: NzText.bodyStrong.copyWith(color: c.text), overflow: TextOverflow.ellipsis),
                          Text(shortDate(p.date, lang), style: NzText.tiny.copyWith(color: c.textFaint)),
                        ]),
                      ),
                      if (h.length > 1) ...[
                        SizedBox(width: 60, height: 26, child: _Spark(values: [for (final e in h) e.value], lowerIsBetter: p.lowerIsBetter)),
                        const SizedBox(width: 10),
                      ],
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(fmtPrValue(p.value, p.unit), style: NzText.bodyStrong.copyWith(color: c.text)),
                        if (imp > 0.5) Text('+${imp.round()}%', style: NzText.tiny.copyWith(color: c.success)),
                      ]),
                    ]),
                  );
                }),
            ]),
    );
  }
}

class _Spark extends StatelessWidget {
  final List<double> values;
  final bool lowerIsBetter;
  const _Spark({required this.values, required this.lowerIsBetter});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _SparkPainter(values, NzColors.of(context).accent, lowerIsBetter));
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  final bool lower;
  _SparkPainter(this.v, this.color, this.lower);
  @override
  void paint(Canvas canvas, Size size) {
    var mn = v.first, mx = v.first;
    for (final x in v) {
      if (x < mn) mn = x;
      if (x > mx) mx = x;
    }
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final nx = v.length == 1 ? 0.0 : i / (v.length - 1);
      var ny = mx == mn ? 0.5 : (v[i] - mn) / (mx - mn);
      if (lower) ny = 1 - ny;
      final p = Offset(nx * size.width, size.height - ny * (size.height - 4) - 2);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.v != v || o.color != color;
}

class RecentSessionsPanel extends StatelessWidget {
  const RecentSessionsPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final list = finished(app.workouts.all)..sort((a, b) => b.start.compareTo(a.start));
    final lang = I18n.lang;
    return Panel(
      title: t('training.recent'),
      child: list.isEmpty
          ? Text(t('training.noSessions'), style: NzText.small.copyWith(color: c.textMuted))
          : Column(children: [
              for (final s in list.take(10))
                Builder(builder: (_) {
                  final type = app.workoutTypes.byId(s.typeId);
                  return Pressable(
                    scale: 0.985,
                    onTap: () => showSessionDetail(context, s),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        IconTile(iconKey: type?.icon ?? 'dumbbell', color: paletteColor(type?.color ?? 0), size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(type?.name ?? t('training.workout'), style: NzText.bodyStrong.copyWith(color: c.text), overflow: TextOverflow.ellipsis),
                            Text('${shortDate(s.start, lang)} · ${hm(s.start)}', style: NzText.tiny.copyWith(color: c.textMuted)),
                          ]),
                        ),
                        if (s.restCount > 0) ...[MetaItem(icon: Icons.repeat_rounded, text: '${s.restCount}'), const SizedBox(width: 10)],
                        if (s.feel > 0) ...[Icon(Icons.circle, size: 7, color: Color.lerp(c.danger, c.success, (s.feel - 1) / 4)), const SizedBox(width: 10)],
                        Text(fmtHm(s.duration), style: NzText.smallStrong.copyWith(color: c.text)),
                      ]),
                    ),
                  );
                }),
            ]),
    );
  }
}

class ManageTypesLink extends StatelessWidget {
  const ManageTypesLink({super.key});
  @override
  Widget build(BuildContext context) => NzButton(label: t('training.manageTypes'), icon: Icons.tune_rounded, kind: BtnKind.ghost, small: true, onTap: () => showManageTypes(context));
}
