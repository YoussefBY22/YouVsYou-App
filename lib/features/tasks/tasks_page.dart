import '../../ui/kit/kit.dart';
import 'tasks_desktop.dart';
import 'tasks_mobile.dart';

export 'tasks_desktop.dart' show TasksDesktopView;
export 'tasks_mobile.dart' show TasksMobileView;

/// Entry point of the Tasks section. Mobile and desktop designs live in separate widgets.
class TasksPage extends StatelessWidget {
  const TasksPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const TasksMobileView(),
        desktop: (_) => const TasksDesktopView(),
      );
}
