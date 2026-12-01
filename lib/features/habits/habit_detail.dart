import '../../ui/kit/kit.dart';
import 'habit_editor.dart';
import 'habit_widgets.dart';
import 'habits_logic.dart';

/// Streaks, monthly calendar, rate and reminder for one habit.
class HabitDetailPage extends StatefulWidget {
  final String habitId;
  const HabitDetailPage({super.key, required this.habitId});
  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  DateTime month = startOfMonth(today());

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final h = app.habits.byId(widget.habitId);
    if (h == null) {
      return Material(color: c.canvas, child: Center(child: NzButton(label: t('common.close'), kind: BtnKind.ghost, onTap: () => Navigator.of(context).maybePop())));
    }
    final col = paletteColor(h.color);
    final rate30 = habitRate(h, today().subtract(const Duration(days: 29)), today());
    final rateAll = habitRate(h, h.createdAt, today());
    final stats = habitMonthStats(h, month);
    final first = DateTime(month.year, month.month, 1);
    final lead = first.weekday - 1;
    final n = daysInMonth(month);
    final lang = I18n.lang;

    Widget big(String v, String l, IconData i, Color ic) => Expanded(
          child: Panel(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(i, size: 20, color: ic),
              const SizedBox(height: 10),
              Text(v, style: NzText.number(28).copyWith(color: c.text)),
              Text(l, style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
        );

    return Material(
      color: c.canvas,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
              children: [
                Row(children: [
                  NzIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 12),
                  IconTile(iconKey: h.icon, color: col, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.name, style: NzText.h2.copyWith(color: c.text), overflow: TextOverflow.ellipsis),
                      Text(_freqText(h), style: NzText.small.copyWith(color: c.textMuted)),
                    ]),
                  ),
                  NzButton(label: t('common.edit'), kind: BtnKind.ghost, small: true, icon: Icons.edit_rounded, onTap: () => showHabitEditor(context, habit: h)),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  big('${habitStreak(h)}', t('habits.current'), Icons.local_fire_department_rounded, c.accent),
                  const SizedBox(width: 10),
                  big('${habitBestStreak(h)}', t('habits.best'), Icons.emoji_events_outlined, c.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Panel(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ProgressRing(value: rate30, size: 40, stroke: 5, color: col),
                        const SizedBox(height: 8),
                        Text(t('habits.rate30'), style: NzText.small.copyWith(color: c.textMuted)),
                      ]),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                Panel(
                  title: t('habits.calendar'),
                  trailing: MonthSwitcher(month: month, onChanged: (m) => setState(() => month = m)),
                  child: Column(children: [
                    Row(children: [
                      for (var d = 1; d <= 7; d++) Expanded(child: Center(child: Text(weekdayName(d, lang, short: true).substring(0, 2), style: NzText.tiny.copyWith(color: c.textFaint)))),
                    ]),
                    const SizedBox(height: 8),
                    LayoutBuilder(builder: (_, box) {
                      final cell = (box.maxWidth - 6 * 6) / 7;
                      return Wrap(spacing: 6, runSpacing: 6, children: [
                        for (var i = 0; i < lead; i++) SizedBox(width: cell, height: cell),
                        for (var d = 1; d <= n; d++) DayCell(habit: h, day: DateTime(month.year, month.month, d), size: cell, showNumber: true),
                      ]);
                    }),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: ProgressLine(value: stats.progress, height: 6)),
                      const SizedBox(width: 10),
                      Text('${stats.actual}/${stats.goal} · ${pct(stats.progress)}', style: NzText.smallStrong.copyWith(color: c.text)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                Panel(
                  title: t('habits.last17'),
                  child: LayoutBuilder(builder: (_, box) {
                    const gap = 3.0;
                    final cell = ((box.maxWidth - gap * 16) / 17).clamp(8.0, 24.0);
                    return HeatGrid(cells: habitHeatCells(h, 17), cell: cell, gap: gap, color: col);
                  }),
                ),
                const SizedBox(height: 14),
                Panel(
                  child: Column(children: [
                    _row(c, Icons.percent_rounded, t('habits.rateAll'), pct(rateAll)),
                    _row(c, Icons.notifications_none_rounded, t('habits.reminder'), h.reminder ?? t('common.none')),
                    _row(c, Icons.flag_outlined, t('habits.target'), '${h.target}${h.unit.isEmpty ? '' : ' ${h.unit}'}'),
                    _row(c, Icons.event_available_outlined, t('habits.totalDone'), '${h.log.entries.where((e) => e.value >= h.target).length}'),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(NzColors c, IconData i, String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(i, size: 18, color: c.textMuted),
          const SizedBox(width: 12),
          Expanded(child: Text(l, style: NzText.body.copyWith(color: c.textMuted))),
          Text(v, style: NzText.bodyStrong.copyWith(color: c.text)),
        ]),
      );

  String _freqText(Habit h) => switch (h.freq) {
        HabitFreq.daily => t('habits.freqDaily'),
        HabitFreq.weekdays => t('habits.freqWeekdays'),
        HabitFreq.custom => (h.days.toList()..sort()).map((d) => weekdayName(d, I18n.lang, short: true)).join(' '),
        HabitFreq.timesPerWeek => t('habits.timesWeek', {'n': h.perWeek}),
      };
}
