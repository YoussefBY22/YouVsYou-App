import 'dart:math' as math;

import '../../ui/kit/kit.dart';
import 'habit_detail.dart';
import 'habits_logic.dart';

/// Ring made of [segments] arcs (1 = continuous, filled by [value] 0..1; >1 = [filled] segments lit).
class SegRing extends StatelessWidget {
  final double size, stroke;
  final double value;
  final int segments, filled;
  final Color color, track;
  final Widget? center;
  const SegRing({super.key, required this.size, this.stroke = 5, this.value = 0, this.segments = 1, this.filled = 0, required this.color, required this.track, this.center});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0.0, 1.0)),
        duration: Nz.med,
        curve: Nz.ease,
        builder: (_, v, __) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _SegPainter(v, stroke, segments, filled, color, track), child: Center(child: center)),
        ),
      );
}

class _SegPainter extends CustomPainter {
  final double v, stroke;
  final int segments, filled;
  final Color color, track;
  _SegPainter(this.v, this.stroke, this.segments, this.filled, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    if (segments <= 1) {
      canvas.drawArc(r, 0, math.pi * 2, false, p(track));
      if (v > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p(color));
      return;
    }
    final gap = segments > 8 ? 0.12 : 0.22;
    final seg = math.pi * 2 / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(r, -math.pi / 2 + seg * i + gap / 2, seg - gap, false, p(i < filled ? color : track));
    }
  }

  @override
  bool shouldRepaint(_SegPainter o) => o.v != v || o.filled != filled || o.color != color || o.track != track || o.segments != segments;
}

/// Month switcher "‹ December 2026 ›".
class MonthSwitcher extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  const MonthSwitcher({super.key, required this.month, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final name = monthName(month.month, I18n.lang);
    final label = '${name[0].toUpperCase()}${name.substring(1)} ${month.year}';
    final isCur = month.year == today().year && month.month == today().month;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      NzIconButton(icon: Icons.chevron_left_rounded, size: 32, onTap: () => onChanged(DateTime(month.year, month.month - 1, 1))),
      SizedBox(width: 124, child: Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.h3.copyWith(color: c.text))),
      NzIconButton(icon: Icons.chevron_right_rounded, size: 32, onTap: () => onChanged(DateTime(month.year, month.month + 1, 1))),
      if (!isCur) ...[const SizedBox(width: 6), NzButton(label: t('common.today'), kind: BtnKind.ghost, small: true, onTap: () => onChanged(startOfMonth(today())))],
    ]);
  }
}

/// Toggle a day: tap = next count, secondary/long press = reset.
void tapHabitDay(AppState app, Habit h, DateTime d) {
  if (dateOnly(d).isAfter(today())) return;
  app.checkHabit(h, day: d);
}

void resetHabitDay(AppState app, Habit h, DateTime d) {
  if (dateOnly(d).isAfter(today())) return;
  app.checkHabit(h, day: d, setTo: 0);
}

/// Square day cell used by the monthly grid and the detail calendar.
class DayCell extends StatelessWidget {
  final Habit habit;
  final DateTime day;
  final double size;
  final bool showNumber;
  const DayCell({super.key, required this.habit, required this.day, this.size = 26, this.showNumber = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final st = habitCellState(habit, day);
    final col = paletteColor(habit.color);
    final isToday = sameDay(day, today());
    final n = habit.countOn(day);
    Color bg;
    Color fg = c.textFaint;
    switch (st) {
      case CellState.done:
        bg = c.accent;
        fg = Colors.black;
      case CellState.partial:
        bg = c.bronze;
        fg = Colors.white;
      case CellState.missed:
        bg = c.pillIdle;
      case CellState.notDue:
        bg = c.pillIdle.withValues(alpha: 0.3);
      case CellState.future:
        bg = c.pillIdle.withValues(alpha: 0.18);
    }
    String? label;
    if (st == CellState.partial) label = '$n';
    if (showNumber && st != CellState.partial) label = '${day.day}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => tapHabitDay(context.appRead, habit, day),
      onLongPress: () => resetHabitDay(context.appRead, habit, day),
      onSecondaryTap: () => resetHabitDay(context.appRead, habit, day),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: Nz.fast,
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(size * 0.3),
            border: isToday ? Border.all(color: st == CellState.done ? col : c.text.withValues(alpha: 0.6), width: 1.4) : null,
          ),
          child: st == CellState.done && !showNumber
              ? Icon(Icons.check_rounded, size: size * 0.6, color: fg)
              : (label == null ? null : Text(label, style: NzText.tiny.copyWith(color: fg, fontSize: size < 24 ? 9 : 10.5))),
        ),
      ),
    );
  }
}

/// Per-habit card on the desktop page.
class HabitStatCard extends StatelessWidget {
  final Habit habit;
  const HabitStatCard({super.key, required this.habit});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final h = habit;
    final col = paletteColor(h.color);
    final rate = habitRate(h, today().subtract(const Duration(days: 29)), today());
    return Panel(
      onTap: () => Nav.push(context, HabitDetailPage(habitId: h.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(iconKey: h.icon, color: col, size: 38),
          const SizedBox(width: 10),
          Expanded(child: Text(h.name, style: NzText.h3.copyWith(color: c.text), overflow: TextOverflow.ellipsis)),
          ProgressRing(value: rate, size: 46, stroke: 5, color: col),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _mini(c, '${habitStreak(h)}', t('habits.current'), Icons.local_fire_department_rounded, c.accent),
          const SizedBox(width: 20),
          _mini(c, '${habitBestStreak(h)}', t('habits.best'), Icons.emoji_events_outlined, c.textMuted),
          const Spacer(),
          Text(t('habits.rate30'), style: NzText.tiny.copyWith(color: c.textFaint)),
        ]),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (_, box) {
          const gap = 3.0;
          final cell = ((box.maxWidth - gap * 16) / 17).clamp(6.0, 16.0);
          return HeatGrid(cells: habitHeatCells(h, 17), cell: cell, gap: gap, color: col);
        }),
      ]),
    );
  }

  Widget _mini(NzColors c, String v, String l, IconData i, Color ic) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 18, color: ic),
        const SizedBox(width: 5),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: NzText.number(20).copyWith(color: c.text)),
          Text(l, style: NzText.tiny.copyWith(color: c.textMuted)),
        ]),
      ]);
}

class XpCard extends StatelessWidget {
  const XpCard({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final xp = context.app.xp;
    return Panel(
      child: Row(children: [
        ProgressRing(
          value: xp.progress,
          size: 84,
          stroke: 8,
          center: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${xp.level}', style: NzText.number(26).copyWith(color: c.text)),
            Text(t('habits.lvl'), style: NzText.tiny.copyWith(color: c.textMuted, fontSize: 9.5)),
          ]),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('common.level', {'n': xp.level}), style: NzText.h3.copyWith(color: c.text)),
            const SizedBox(height: 2),
            Text('${xp.intoLevel} / ${xp.levelSize} XP', style: NzText.small.copyWith(color: c.textMuted)),
            const SizedBox(height: 8),
            ProgressLine(value: xp.progress, height: 6),
            const SizedBox(height: 8),
            Text(t('habits.xpPerCheck'), style: NzText.tiny.copyWith(color: c.textFaint)),
          ]),
        ),
      ]),
    );
  }
}
