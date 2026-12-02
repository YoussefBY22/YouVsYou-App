import '../tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'widgets/overview_cards.dart';
import '../rival/race_card.dart';

class OverviewDesktopView extends StatelessWidget {
  const OverviewDesktopView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final open = tasksForDay(app.tasks.all, today()).where((x) => !x.isDoneOn(today())).length;
    final (slot, at) = app.prayerCalc.next(DateTime.now());
    final subtitle = t('overview.subtitle', {'n': open, 'p': prayerName(slot), 'time': hm(at)});

    Widget gap(Widget w, int i) => Padding(padding: const EdgeInsets.only(bottom: Nz.s4), child: FadeIn(index: i, child: w));

    return DesktopScroll(children: [
      PageTitle(title: t('nav.overview'), subtitle: subtitle),
      const SizedBox(height: Nz.s5),
      LayoutBuilder(builder: (context, box) {
        final three = box.maxWidth >= 1300 - 48;
        Widget col(List<Widget> items, int start) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < items.length; i++) gap(items[i], start + i),
            ]);
        if (three) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: col(const [StandsPanel(), LifePulseCard(), TrainingWeekCard(height: 110)], 0)),
            const SizedBox(width: Nz.s4),
            Expanded(flex: 4, child: col(const [RaceCard(), UpNextCard(), HabitsTodayCard(), BalanceCard(), SleepCard()], 1)),
            const SizedBox(width: Nz.s4),
            Expanded(flex: 4, child: col(const [TutorialTarget(id: 'home.budget', child: BudgetHero()), TaskStatusCard(), XpCard(), NextPrayerCard()], 2)),
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 6,
            child: col(const [RaceCard(), StandsPanel(), LifePulseCard(), UpNextCard(), HabitsTodayCard(), TrainingWeekCard(height: 110)], 0),
          ),
          const SizedBox(width: Nz.s4),
          Expanded(
            flex: 4,
            child: col(const [TutorialTarget(id: 'home.budget', child: BudgetHero()), TaskStatusCard(), XpCard(), BalanceCard(), SleepCard(), NextPrayerCard()], 1),
          ),
        ]);
      }),
    ]);
  }
}
