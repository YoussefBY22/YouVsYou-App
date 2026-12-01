import '../../ui/kit/kit.dart';
import 'rival_metrics.dart';
import 'rival_tabs.dart';

/// Desktop layout: title + tabs on one line, wide multi-column tab bodies.
class RivalDesktopView extends StatelessWidget {
  final int tab;
  final DateTime day;
  final ValueChanged<int> onTab;
  final ValueChanged<DateTime> onDay;
  const RivalDesktopView({super.key, required this.tab, required this.day, required this.onTab, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.rival'),
        subtitle: t('rival.subtitle', {'n': duel(app, today()).match.round()}),
        actions: [SlidingTabs(tabs: rivalTabLabels(), index: tab, onChanged: onTab)],
      ),
      const SizedBox(height: 20),
      AnimatedSwitcher(duration: Nz.med, child: rivalTabBody(tab: tab, wide: true, day: day, onDay: onDay)),
    ]);
  }
}
