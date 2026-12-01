import '../../ui/kit/kit.dart';

/// Entry point of the Habits section. Mobile and desktop designs live in separate widgets.
class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const HabitsMobileView(),
        desktop: (_) => const HabitsDesktopView(),
      );
}

class HabitsMobileView extends StatelessWidget {
  const HabitsMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.habits'))]);
}

class HabitsDesktopView extends StatelessWidget {
  const HabitsDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.habits'))]);
}
