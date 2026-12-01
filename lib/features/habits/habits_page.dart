import '../../ui/kit/kit.dart';
import 'habits_desktop.dart';
import 'habits_mobile.dart';

export 'habits_desktop.dart' show HabitsDesktopView;
export 'habits_mobile.dart' show HabitsMobileView;

/// Entry point of the Habits section. Mobile and desktop designs live in separate widgets.
class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const HabitsMobileView(),
        desktop: (_) => const HabitsDesktopView(),
      );
}
