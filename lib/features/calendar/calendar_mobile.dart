import '../../ui/kit/kit.dart';
import 'calendar_grid.dart';
import 'calendar_page.dart';
import 'calendar_views.dart';
import 'event_editor.dart';

class CalendarMobileView extends StatelessWidget {
  final CalCtl ctl;
  const CalendarMobileView({super.key, required this.ctl});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final Widget body;
    switch (ctl.view) {
      case 0:
        body = Column(key: const ValueKey('day'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          WeekStrip(selected: ctl.day, onDay: ctl.setDay),
          const SizedBox(height: Nz.s3),
          Panel(child: FreeTimeChips(day: ctl.day)),
          const SizedBox(height: Nz.s3),
          Panel(
            padding: const EdgeInsets.fromLTRB(6, 14, 10, 14),
            child: TimeGrid(
              key: ValueKey('g${dayKey(ctl.day)}'),
              days: [ctl.day],
              hourHeight: 60,
              showSleep: ctl.sleep,
              onSlot: (s) => showEventEditor(context, start: s),
            ),
          ),
          const SizedBox(height: Nz.s3),
          const CalLegend(),
        ]);
      case 1:
        final start = startOfWeek(ctl.day);
        body = Panel(
          key: const ValueKey('week'),
          child: Column(children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: c.border)),
              Pressable(onTap: () => ctl.setDay(addDays(start, i), view: 0), child: DayAgenda(day: addDays(start, i), showSleep: ctl.sleep)),
            ],
          ]),
        );
      default:
        body = Panel(
          key: const ValueKey('month'),
          padding: const EdgeInsets.all(Nz.s2),
          child: MonthGrid(month: ctl.day, selected: ctl.day, onDay: (d) => ctl.setDay(d, view: 0)),
        );
    }
    return MobileScroll(children: [
      MobileHeader(
        title: t('nav.calendar'),
        subtitle: longDate(today(), lang),
        actions: [
          ...calActions(context, ctl),
          NzIconButton(icon: Icons.add_rounded, background: c.accent, color: const Color(0xFF1A1206), onTap: () => showEventEditor(context, start: null)),
        ],
      ),
      CalToolbar(ctl: ctl, compact: true),
      const SizedBox(height: Nz.s4),
      AnimatedSwitcher(duration: Nz.med, child: body),
    ]);
  }
}
