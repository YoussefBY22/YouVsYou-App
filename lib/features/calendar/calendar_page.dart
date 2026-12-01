import '../../ui/kit/kit.dart';

/// Entry point of the Calendar section. Mobile and desktop designs live in separate widgets.
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const CalendarMobileView(),
        desktop: (_) => const CalendarDesktopView(),
      );
}

class CalendarMobileView extends StatelessWidget {
  const CalendarMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.calendar'))]);
}

class CalendarDesktopView extends StatelessWidget {
  const CalendarDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.calendar'))]);
}
