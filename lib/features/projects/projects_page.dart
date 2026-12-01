import '../../ui/kit/kit.dart';

/// Entry point of the Projects section. Mobile and desktop designs live in separate widgets.
class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const ProjectsMobileView(),
        desktop: (_) => const ProjectsDesktopView(),
      );
}

class ProjectsMobileView extends StatelessWidget {
  const ProjectsMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.projects'))]);
}

class ProjectsDesktopView extends StatelessWidget {
  const ProjectsDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.projects'))]);
}
