import '../../ui/kit/kit.dart';
import 'projects_desktop.dart';
import 'projects_mobile.dart';

export 'projects_desktop.dart' show ProjectsDesktopView;
export 'projects_mobile.dart' show ProjectsMobileView;

/// Entry point of the Projects section. Mobile and desktop designs live in separate widgets.
class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const ProjectsMobileView(),
        desktop: (_) => const ProjectsDesktopView(),
      );
}
