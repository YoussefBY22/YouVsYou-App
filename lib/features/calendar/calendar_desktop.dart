import '../../ui/kit/kit.dart';
import 'calendar_grid.dart';
import 'calendar_page.dart';
import 'calendar_views.dart';
import 'event_editor.dart';

class CalendarDesktopView extends StatelessWidget {
  final CalCtl ctl;
  const CalendarDesktopView({super.key, required this.ctl});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final gridH = (MediaQuery.sizeOf(context).height - 330).clamp(460.0, 900.0);
    final Widget body;
    switch (ctl.view) {
      case 0:
        body = Row(key: const ValueKey('day'), crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Panel(
              padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
              child: SizedBox(
                height: gridH,
                child: TimeGrid(key: ValueKey('g${dayKey(ctl.day)}'), days: [ctl.day], hourHeight: 60, scrollSelf: true, showSleep: ctl.sleep, onSlot: (s) => showEventEditor(context, start: s)),
              ),
            ),
          ),
          const SizedBox(width: Nz.s4),
          SizedBox(
            width: 320,
            child: Column(children: [
              Panel(child: FreeTimeChips(day: ctl.day)),
              const SizedBox(height: Nz.s4),
              Panel(title: t('calendar.agenda'), child: DayAgenda(day: ctl.day, showSleep: ctl.sleep, header: false)),
              const SizedBox(height: Nz.s4),
              const Panel(child: CalLegend()),
            ]),
          ),
        ]);
      case 1:
        final start = startOfWeek(ctl.day);
        body = Column(key: const ValueKey('week'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Panel(
            padding: const EdgeInsets.fromLTRB(8, 14, 12, 8),
            child: SizedBox(
              height: gridH + 56,
              child: TimeGrid(
                key: ValueKey('w${dayKey(start)}'),
                days: [for (var i = 0; i < 7; i++) addDays(start, i)],
                header: true,
                hourHeight: 56,
                scrollSelf: true,
                showSleep: ctl.sleep,
                onSlot: (s) => showEventEditor(context, start: s),
                onDayTap: (d) => ctl.setDay(d, view: 0),
              ),
            ),
          ),
          const SizedBox(height: Nz.s3),
          Panel(child: FreeTimeChips(day: sameDay(today(), ctl.day) || (ctl.day.isAfter(start.subtract(const Duration(days: 1))) && ctl.day.isBefore(addDays(start, 7)) && today().isAfter(start.subtract(const Duration(days: 1))) && today().isBefore(addDays(start, 7))) ? today() : ctl.day)),
        ]);
      default:
        body = Panel(
          key: const ValueKey('month'),
          child: MonthGrid(month: ctl.day, selected: ctl.day, tall: true, onDay: (d) => ctl.setDay(d, view: 0)),
        );
    }
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.calendar'),
        subtitle: t('calendar.subtitle', {'n': calItemCount(app)}),
        actions: [
          ...calActions(context, ctl),
          NzButton(label: t('calendar.event'), icon: Icons.add_rounded, onTap: () => showEventEditor(context)),
        ],
      ),
      const SizedBox(height: Nz.s4),
      CalToolbar(ctl: ctl),
      const SizedBox(height: Nz.s4),
      AnimatedSwitcher(duration: Nz.med, child: body),
    ]);
  }
}

/// Number of events + due tasks planned from today (for the subtitle).
int calItemCount(AppState app) {
  final t0 = today();
  final e = app.events.all.where((x) => x.recurrence != Recurrence.none || !x.end.isBefore(t0)).length;
  final tk = app.tasks.all.where((x) => !x.isDone && x.due != null && !x.due!.isBefore(t0)).length;
  return e + tk;
}
