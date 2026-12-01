import '../../ui/kit/kit.dart';
import 'rival_desktop.dart';
import 'rival_metrics.dart';
import 'rival_mobile.dart';

/// You vs You — duel with the ideal self.
/// Tabs: Duel · Ideal day · History · Compare · Standards.
class RivalPage extends StatefulWidget {
  const RivalPage({super.key});
  @override
  State<RivalPage> createState() => _RivalPageState();
}

class _RivalPageState extends State<RivalPage> {
  int _tab = 0;
  DateTime _day = today();

  @override
  void initState() {
    super.initState();
    // first open: seed the default standards (stable ids → both devices agree)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ensureIdealSeeded(context.appRead);
    });
  }

  void _setDay(DateTime d) => setState(() => _day = dateOnly(d));

  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => RivalMobileView(tab: _tab, day: _day, onTab: (i) => setState(() => _tab = i), onDay: _setDay),
        desktop: (_) => RivalDesktopView(tab: _tab, day: _day, onTab: (i) => setState(() => _tab = i), onDay: _setDay),
      );
}
