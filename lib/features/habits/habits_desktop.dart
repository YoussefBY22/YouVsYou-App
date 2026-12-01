import '../../ui/kit/kit.dart';
import 'habit_editor.dart';
import 'habit_widgets.dart';
import 'habits_logic.dart';

class HabitsDesktopView extends StatefulWidget {
  const HabitsDesktopView({super.key});
  @override
  State<HabitsDesktopView> createState() => _HabitsDesktopViewState();
}

class _HabitsDesktopViewState extends State<HabitsDesktopView> {
  DateTime month = startOfMonth(today());

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final habits = activeHabits(app.habits.all);
    final (done, due) = habitsDay(habits, today());
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.habits'),
        subtitle: t('habits.subtitle', {'d': done, 't': due, 's': perfectDayStreak(habits)}),
        actions: [NzButton(label: t('habits.newHabit'), icon: Icons.add_rounded, onTap: () => showHabitEditor(context))],
      ),
      const SizedBox(height: 20),
      if (habits.isEmpty)
        Panel(child: Center(child: EmptyState(icon: Icons.local_fire_department_rounded, title: t('habits.empty'), body: t('habits.emptyBody'), action: NzButton(label: t('habits.newHabit'), onTap: () => showHabitEditor(context)))))
      else ...[
        FadeIn(
          child: Panel(
            title: t('habits.monthly'),
            trailing: MonthSwitcher(month: month, onChanged: (m) => setState(() => month = m)),
            child: _MonthGrid(habits: habits, month: month),
          ),
        ),
        const SizedBox(height: 16),
        FadeIn(index: 1, child: const XpCard()),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (_, box) {
          const gap = 16.0;
          final cols = box.maxWidth > 1100 ? 3 : 2;
          final w = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (var i = 0; i < habits.length; i++) SizedBox(width: w, child: FadeIn(index: i + 2, child: HabitStatCard(habit: habits[i]))),
          ]);
        }),
      ],
    ]);
  }
}

class _MonthGrid extends StatelessWidget {
  final List<Habit> habits;
  final DateTime month;
  const _MonthGrid({required this.habits, required this.month});

  static const _labelW = 180.0, _cell = 26.0, _gap = 4.0, _statW = 62.0;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final n = daysInMonth(month);
    final lang = I18n.lang;
    Widget head(String s, double w) => SizedBox(width: w, child: Text(s, textAlign: TextAlign.center, style: NzText.tiny.copyWith(color: c.textFaint)));
    return LayoutBuilder(builder: (_, box) {
      final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const SizedBox(width: _labelW),
          for (var d = 1; d <= n; d++)
            Builder(builder: (_) {
              final date = DateTime(month.year, month.month, d);
              final isToday = sameDay(date, today());
              final future = date.isAfter(today());
              return Container(
                width: _cell,
                margin: const EdgeInsets.only(right: _gap),
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(color: isToday ? c.panelAlt : null, borderRadius: BorderRadius.circular(8), border: isToday ? Border.all(color: c.accent.withValues(alpha: 0.6)) : null),
                child: Column(children: [
                  Text(weekdayName(date.weekday, lang, short: true).substring(0, 1).toUpperCase(), style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 9.5)),
                  Text('$d', style: NzText.tiny.copyWith(color: isToday ? c.accent : (future ? c.textFaint : c.textMuted))),
                ]),
              );
            }),
          const SizedBox(width: 8),
          head(t('habits.goal'), _statW),
          head(t('habits.actual'), _statW),
          head(t('habits.left'), _statW),
          head(t('habits.progress'), 110),
        ]),
        const SizedBox(height: 6),
        for (final h in habits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              SizedBox(
                width: _labelW,
                child: Row(children: [
                  IconTile(iconKey: h.icon, color: paletteColor(h.color), size: 28),
                  const SizedBox(width: 8),
                  Expanded(child: Text(h.name, style: NzText.small.copyWith(color: c.text), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              for (var d = 1; d <= n; d++)
                Padding(
                  padding: const EdgeInsets.only(right: _gap),
                  child: DayCell(habit: h, day: DateTime(month.year, month.month, d), size: _cell),
                ),
              const SizedBox(width: 8),
              Builder(builder: (_) {
                final s = habitMonthStats(h, month);
                Widget num(int v) => SizedBox(width: _statW, child: Text('$v', textAlign: TextAlign.center, style: NzText.smallStrong.copyWith(color: c.text)));
                return Row(children: [
                  num(s.goal),
                  num(s.actual),
                  num(s.left),
                  SizedBox(
                    width: 110,
                    child: Row(children: [
                      Expanded(child: ProgressLine(value: s.progress, height: 6)),
                      SizedBox(width: 38, child: Text(pct(s.progress), textAlign: TextAlign.right, style: NzText.tiny.copyWith(color: c.textMuted))),
                    ]),
                  ),
                ]);
              }),
            ]),
          ),
        const SizedBox(height: 8),
        Text(t('habits.gridHint'), style: NzText.tiny.copyWith(color: c.textFaint)),
      ]);
      final width = _labelW + n * (_cell + _gap) + 8 + _statW * 3 + 110;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(constraints: BoxConstraints(minWidth: box.maxWidth > width ? box.maxWidth : width), child: content),
      );
    });
  }
}
