import '../../ui/kit/kit.dart';
import 'habit_detail.dart';
import 'habit_editor.dart';
import 'habit_widgets.dart';
import 'habits_logic.dart';

class HabitsMobileView extends StatelessWidget {
  const HabitsMobileView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final habits = activeHabits(app.habits.all);
    final todayH = habits.where((h) => h.isDueOn(today())).toList()
      ..sort((a, b) => (a.doneOn(today()) ? 1 : 0).compareTo(b.doneOn(today()) ? 1 : 0));
    final other = habits.where((h) => !h.isDueOn(today())).toList();
    final (done, due) = habitsDay(habits, today());
    final streak = perfectDayStreak(habits);
    const ink = Color(0xFF1A1206);
    return MobileScroll(children: [
      MobileHeader(
        title: t('nav.habits'),
        subtitle: longDate(today(), I18n.lang),
        actions: [NzIconButton(icon: Icons.add_rounded, onTap: () => showHabitEditor(context))],
      ),
      FadeIn(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.r4 + 4)),
          child: Row(children: [
            SegRing(
              size: 92,
              stroke: 9,
              value: due == 0 ? 0 : done / due,
              color: ink,
              track: ink.withValues(alpha: 0.16),
              center: Text('$done/$due', style: NzText.number(22).copyWith(color: ink)),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('habits.today'), style: NzText.small.copyWith(color: ink.withValues(alpha: 0.7))),
                const SizedBox(height: 4),
                Text(due > 0 && done == due ? t('habits.allDone') : t('habits.doneOf', {'d': done, 't': due}), style: NzText.h2.copyWith(color: ink)),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.local_fire_department_rounded, size: 18, color: ink),
                  const SizedBox(width: 4),
                  Text(t('habits.perfectStreak', {'n': streak}), style: NzText.smallStrong.copyWith(color: ink)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      if (habits.isEmpty)
        EmptyState(icon: Icons.local_fire_department_rounded, title: t('habits.empty'), body: t('habits.emptyBody'), action: NzButton(label: t('habits.newHabit'), onTap: () => showHabitEditor(context)))
      else ...[
        for (var i = 0; i < todayH.length; i++) FadeIn(index: i + 1, child: Padding(padding: const EdgeInsets.only(bottom: 10), child: HabitRow(habit: todayH[i]))),
        if (other.isNotEmpty) ...[
          const SizedBox(height: 6),
          Padding(padding: const EdgeInsets.only(bottom: 8, left: 4), child: Overline(t('habits.notToday'))),
          for (final h in other) Padding(padding: const EdgeInsets.only(bottom: 10), child: Opacity(opacity: 0.55, child: HabitRow(habit: h, dueToday: false))),
        ],
        const SizedBox(height: 8),
        const XpCard(),
      ],
    ]);
  }
}

class HabitRow extends StatelessWidget {
  final Habit habit;
  final bool dueToday;
  const HabitRow({super.key, required this.habit, this.dueToday = true});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.appRead;
    final h = habit;
    final col = paletteColor(h.color);
    final n = h.countOn(today());
    final done = n >= h.target;
    final multi = h.target > 1;
    final streak = habitStreak(h);
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: Row(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => app.checkHabit(h),
          onLongPress: () => app.checkHabit(h, setTo: 0),
          child: SegRing(
            size: 58,
            stroke: 6,
            value: multi ? 0 : (done ? 1 : 0),
            segments: multi ? (h.target > 12 ? 12 : h.target) : 1,
            filled: multi ? (h.target > 12 ? (n / h.target * 12).floor() : n) : 0,
            color: done ? c.accent : col,
            track: c.pillIdle,
            center: AnimatedSwitcher(
              duration: Nz.fast,
              child: done
                  ? Container(key: const ValueKey('d'), width: 38, height: 38, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.black, size: 22))
                  : (multi
                      ? Text('$n', key: const ValueKey('n'), style: NzText.number(18).copyWith(color: c.text))
                      : Icon(NzIcons.of(h.icon), key: const ValueKey('i'), size: 22, color: col)),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Pressable(
            scale: 0.98,
            onTap: () => Nav.push(context, HabitDetailPage(habitId: h.id)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.name, style: NzText.bodyStrong.copyWith(color: c.text, decoration: done ? TextDecoration.lineThrough : null, decorationColor: c.textFaint), overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Row(children: [
                if (multi) ...[Text('$n/${h.target}${h.unit.isEmpty ? '' : ' ${h.unit}'}', style: NzText.tiny.copyWith(color: c.textMuted)), const SizedBox(width: 10)],
                if (streak > 0) MetaItem(icon: Icons.local_fire_department_rounded, text: '$streak', color: c.accent),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                for (final d in lastDays(7))
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: switch (habitCellState(h, d)) {
                        CellState.done => c.accent,
                        CellState.partial => c.bronze,
                        CellState.missed => c.pillIdle,
                        _ => c.pillIdle.withValues(alpha: 0.35),
                      },
                      border: sameDay(d, today()) ? Border.all(color: c.textMuted, width: 1) : null,
                    ),
                  ),
              ]),
            ]),
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: c.textFaint, size: 20),
      ]),
    );
  }
}
