import '../../ui/kit/kit.dart';
import 'calendar_mobile.dart';
import 'calendar_desktop.dart';
import 'ics.dart';

/// View state shared by the phone and desktop calendar views.
class CalCtl extends ChangeNotifier {
  int view = 0; // 0 day, 1 week, 2 month
  DateTime day = today();
  bool sleep = false;

  void setView(int v) {
    view = v;
    notifyListeners();
  }

  void setDay(DateTime d, {int? view}) {
    day = dateOnly(d);
    if (view != null) this.view = view;
    notifyListeners();
  }

  void toggleSleep() {
    sleep = !sleep;
    notifyListeners();
  }

  void shift(int dir) {
    switch (view) {
      case 0:
        day = addDays(day, dir);
      case 1:
        day = addDays(day, 7 * dir);
      default:
        day = DateTime(day.year, day.month + dir, 1);
    }
    notifyListeners();
  }

  String label(String lang) {
    switch (view) {
      case 0:
        return longDate(day, lang);
      case 1:
        final s = startOfWeek(day);
        return '${shortDate(s, lang)} – ${shortDate(addDays(s, 6), lang)}';
      default:
        return '${monthName(day.month, lang)} ${day.year}';
    }
  }
}

/// Entry point of the Calendar section. Mobile and desktop designs live in separate widgets.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final _ctl = CalCtl();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _ctl,
        builder: (context, _) => Responsive(
          mobile: (_) => CalendarMobileView(ctl: _ctl),
          desktop: (_) => CalendarDesktopView(ctl: _ctl),
        ),
      );
}

/// Builds the .ics file, saves it and explains how to import it.
Future<void> exportCalendarIcs(BuildContext context) async {
  final app = context.appRead;
  final ics = buildIcs(events: app.events.all, tasks: app.tasks.all, now: DateTime.now());
  final path = await app.platform.exportFile('nizam-calendar.ics', ics);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(seconds: 9),
      content: Text(path == null ? t('calendar.exportFail') : t('calendar.exported', {'path': path})),
    ));
}

/// Day / Week / Month tabs + navigation arrows + current range label.
class CalToolbar extends StatelessWidget {
  final CalCtl ctl;
  final bool compact;
  const CalToolbar({super.key, required this.ctl, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final tabs = SlidingTabs(
      tabs: [t('calendar.day'), t('common.week'), t('common.month')],
      index: ctl.view,
      onChanged: ctl.setView,
      expand: compact,
    );
    final nav = Row(mainAxisSize: MainAxisSize.min, children: [
      NzIconButton(icon: Icons.chevron_left_rounded, size: 34, onTap: () => ctl.shift(-1)),
      const SizedBox(width: 6),
      NzButton(label: t('common.today'), kind: BtnKind.ghost, small: true, onTap: () => ctl.setDay(today())),
      const SizedBox(width: 6),
      NzIconButton(icon: Icons.chevron_right_rounded, size: 34, onTap: () => ctl.shift(1)),
    ]);
    final label = AnimatedSwitcher(
      duration: Nz.fast,
      child: Text(ctl.label(lang), key: ValueKey(ctl.label(lang)), style: NzText.h3.copyWith(color: c.text)),
    );
    if (compact) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tabs,
        const SizedBox(height: 10),
        Row(children: [Expanded(child: label), nav]),
      ]);
    }
    return Row(children: [tabs, const SizedBox(width: 20), nav, const SizedBox(width: 16), Expanded(child: label)]);
  }
}

/// Buttons shared by both headers: sleep layer toggle, export .ics, new event.
List<Widget> calActions(BuildContext context, CalCtl ctl, {bool withAdd = true}) {
  final c = NzColors.of(context);
  return [
    NzIconButton(
      icon: Icons.bedtime_outlined,
      tooltip: t('calendar.showSleep'),
      color: ctl.sleep ? c.info : null,
      background: ctl.sleep ? c.info.withValues(alpha: 0.15) : null,
      onTap: ctl.toggleSleep,
    ),
    NzIconButton(icon: Icons.ios_share_rounded, tooltip: t('calendar.export'), onTap: () => exportCalendarIcs(context)),
  ];
}
