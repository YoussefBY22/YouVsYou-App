import '../../ui/kit/kit.dart';
import 'overview_desktop.dart';
import 'overview_mobile.dart';

export 'overview_desktop.dart';
export 'overview_mobile.dart';
export 'overview_logic.dart' show lifeScore;

/// Entry point of the Overview section. Mobile and desktop designs live in separate widgets.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const OverviewMobileView(),
        desktop: (_) => const OverviewDesktopView(),
      );
}
