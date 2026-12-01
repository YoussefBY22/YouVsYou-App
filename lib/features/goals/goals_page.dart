import '../../ui/kit/kit.dart';

/// Entry point of the Goals section. Mobile and desktop designs live in separate widgets.
class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const GoalsMobileView(),
        desktop: (_) => const GoalsDesktopView(),
      );
}

class GoalsMobileView extends StatelessWidget {
  const GoalsMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.goals'))]);
}

class GoalsDesktopView extends StatelessWidget {
  const GoalsDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.goals'))]);
}
