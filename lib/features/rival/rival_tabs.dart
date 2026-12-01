import '../../ui/kit/kit.dart';
import 'rival_compare.dart';
import 'rival_duel.dart';
import 'rival_history.dart';
import 'rival_standards.dart';
import 'rival_timeline.dart';

List<String> rivalTabLabels() => [t('rival.tab.duel'), t('rival.tab.ideal'), t('rival.tab.history'), t('rival.tab.compare'), t('rival.tab.standards')];

/// Body of the selected tab; [wide] picks the desktop or mobile layout of that tab.
Widget rivalTabBody({required int tab, required bool wide, required DateTime day, required ValueChanged<DateTime> onDay}) {
  final body = switch (tab) {
    0 => DuelTab(wide: wide),
    1 => IdealDayTab(wide: wide, day: day, onDay: onDay),
    2 => HistoryTab(wide: wide, day: day, onDay: onDay),
    3 => CompareTab(wide: wide),
    _ => StandardsTab(wide: wide),
  };
  return KeyedSubtree(key: ValueKey('rival-tab-$tab-$wide'), child: body);
}
