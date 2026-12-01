import 'dart:async';

import '../../../ui/kit/kit.dart';

/// Rebuilds its child every second (live countdowns).
class Tick extends StatefulWidget {
  final Widget Function(BuildContext, DateTime) builder;
  const Tick({super.key, required this.builder});
  @override
  State<Tick> createState() => _TickState();
}

class _TickState extends State<Tick> {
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
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// Small round arrow button (→ section).
class RoundArrow extends StatelessWidget {
  final VoidCallback onTap;
  final bool dark;
  const RoundArrow({super.key, required this.onTap, this.dark = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dark ? Colors.black.withValues(alpha: 0.18) : c.panelAlt,
          border: Border.all(color: dark ? Colors.transparent : c.border),
        ),
        child: Icon(Icons.arrow_outward_rounded, size: 15, color: dark ? Colors.black : c.textMuted),
      ),
    );
  }
}

String greetingKey([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h < 12) return 'greet.morning';
  if (h < 18) return 'greet.afternoon';
  return 'greet.evening';
}

/// Round check + title + project + time. Toggles the task for today.
class TaskRow extends StatelessWidget {
  final Task task;
  final bool compact;
  const TaskRow({super.key, required this.task, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final day = today();
    final done = task.isDoneOn(day);
    final project = app.projects.byId(task.projectId);
    final time = task.hasTime && task.due != null ? hm(task.due!) : null;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 5 : 7),
      child: Row(children: [
        Pressable(
          scale: 0.85,
          onTap: () => app.toggleTask(task),
          child: AnimatedContainer(
            duration: Nz.fast,
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? c.pillDone : Colors.transparent,
              border: Border.all(color: done ? c.pillDone : (task.isOverdue ? c.danger : c.textFaint), width: 1.5),
            ),
            child: AnimatedOpacity(
              duration: Nz.fast,
              opacity: done ? 1 : 0,
              child: Icon(Icons.check_rounded, size: 15, color: c.pillDoneText),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedDefaultTextStyle(
              duration: Nz.fast,
              style: NzText.bodyStrong.copyWith(
                color: done ? c.textFaint : c.text,
                decoration: done ? TextDecoration.lineThrough : null,
                decorationColor: c.textFaint,
              ),
              child: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (project != null)
              Row(children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: paletteColor(project.color), shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Flexible(child: Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textMuted))),
              ]),
          ]),
        ),
        if (time != null) Text(time, style: NzText.small.copyWith(color: task.isOverdue ? c.danger : c.textMuted)),
        if (task.priority >= 2 && !done) ...[
          const SizedBox(width: 8),
          Icon(Icons.keyboard_double_arrow_up_rounded, size: 15, color: c.accent),
        ],
      ]),
    );
  }
}

/// Tiny legend row: dot + label + count.
class LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  const LegendRow({super.key, required this.color, required this.label, required this.count});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r1)),
      child: Row(children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: NzText.small.copyWith(color: c.textMuted))),
        AnimatedNumber(value: count.toDouble(), format: (v) => v.round().toString(), style: NzText.smallStrong.copyWith(color: c.text)),
      ]),
    );
  }
}

/// Next prayer: name + live countdown + five state dots for today.
class NextPrayerBody extends StatelessWidget {
  final bool onAccent; // rendered inside the amber hero card
  final bool big;
  const NextPrayerBody({super.key, this.onAccent = false, this.big = true});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final fg = onAccent ? Colors.black : c.text;
    final muted = onAccent ? Colors.black.withValues(alpha: 0.6) : c.textMuted;
    final day = app.prayerDay(today());
    return Tick(builder: (ctx, now) {
      final (slot, at) = app.prayerCalc.next(now);
      final left = at.difference(now);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(Icons.mosque_outlined, size: 15, color: muted),
          const SizedBox(width: 6),
          Flexible(child: Text('${prayerName(slot)} · ${hm(at)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: muted))),
        ]),
        SizedBox(height: big ? 8 : 4),
        Text(clock(left.isNegative ? Duration.zero : left), style: NzText.number(big ? 34 : 24).copyWith(color: fg)),
        SizedBox(height: big ? 12 : 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (final s in Salah.values) ...[
            _dot(c, day.mark(s), onAccent, s.name == slot.name),
            const SizedBox(width: 7),
          ],
        ]),
      ]);
    });
  }

  Widget _dot(NzColors c, PrayerMark m, bool onAccent, bool next) {
    final Color col;
    switch (m) {
      case PrayerMark.onTime:
      case PrayerMark.jamaah:
        col = onAccent ? Colors.black : c.pillDone;
      case PrayerMark.late:
      case PrayerMark.qada:
        col = c.bronze;
      case PrayerMark.missed:
        col = c.danger;
      case PrayerMark.none:
        col = onAccent ? Colors.black.withValues(alpha: 0.22) : c.pillIdle;
    }
    return AnimatedContainer(
      duration: Nz.med,
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: col,
        shape: BoxShape.circle,
        border: next ? Border.all(color: onAccent ? Colors.black : c.accent, width: 1.5) : null,
      ),
    );
  }
}

/// Quick-check chips for today's habits.
class HabitChips extends StatelessWidget {
  const HabitChips({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final day = today();
    final due = app.habits.all.where((h) => !h.archived && h.isDueOn(day)).toList()..sort((a, b) => a.order.compareTo(b.order));
    if (due.isEmpty) {
      return Text(t('overview.noHabits'), style: NzText.small.copyWith(color: c.textMuted));
    }
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final h in due)
        Pressable(
          scale: 0.94,
          onTap: () => app.checkHabit(h),
          child: AnimatedContainer(
            duration: Nz.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: h.doneOn(day) ? c.pillDone : c.panelAlt,
              borderRadius: BorderRadius.circular(Nz.rPill),
              border: Border.all(color: h.doneOn(day) ? Colors.transparent : c.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(h.doneOn(day) ? Icons.check_rounded : NzIcons.of(h.icon), size: 15, color: h.doneOn(day) ? c.pillDoneText : paletteColor(h.color)),
              const SizedBox(width: 6),
              Text(h.name, style: NzText.smallStrong.copyWith(color: h.doneOn(day) ? c.pillDoneText : c.text)),
              if (h.target > 1) ...[
                const SizedBox(width: 6),
                Text('${h.countOn(day)}/${h.target}', style: NzText.tiny.copyWith(color: h.doneOn(day) ? c.pillDoneText : c.textMuted)),
              ],
            ]),
          ),
        ),
    ]);
  }
}
