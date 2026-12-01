import '../../ui/kit/kit.dart';

/// Entry point of the Tasks section. Mobile and desktop designs live in separate widgets.
class TasksPage extends StatelessWidget {
  const TasksPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const TasksMobileView(),
        desktop: (_) => const TasksDesktopView(),
      );
}

class TasksMobileView extends StatelessWidget {
  const TasksMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.tasks'))]);
}

class TasksDesktopView extends StatelessWidget {
  const TasksDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.tasks'))]);
}
