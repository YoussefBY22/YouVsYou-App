import '../../ui/kit/kit.dart';
import 'rival_metrics.dart';
import 'rival_tabs.dart';

/// Phone layout: header, scrollable pill tabs, one vertical column.
class RivalMobileView extends StatelessWidget {
  final int tab;
  final DateTime day;
  final ValueChanged<int> onTab;
  final ValueChanged<DateTime> onDay;
  const RivalMobileView({super.key, required this.tab, required this.day, required this.onTab, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return MobileScroll(children: [
      MobileHeader(title: t('nav.rival'), subtitle: t('rival.subtitle', {'n': duel(app, today()).match.round()})),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: SlidingTabs(tabs: rivalTabLabels(), index: tab, onChanged: onTab)),
      const SizedBox(height: 14),
      AnimatedSwitcher(duration: Nz.med, child: rivalTabBody(tab: tab, wide: false, day: day, onDay: onDay)),
    ]);
  }
}
