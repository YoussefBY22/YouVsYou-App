import '../tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'prayer_logic.dart';
import 'prayer_hero.dart';
import 'prayer_stats_widgets.dart';
import 'prayer_today.dart';
import 'prayer_extras.dart';

/// Entry point of the Prayer section. Mobile and desktop designs live in separate widgets.
class PrayerPage extends StatelessWidget {
  const PrayerPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const PrayerMobileView(),
        desktop: (_) => const PrayerDesktopView(),
      );
}

String _subtitle(AppState app, PrayerStats st) {
  final done = app.prayerDay(today()).prayedCount;
  return t('prayer.subtitle', {'done': done, 'streak': st.streak});
}

class PrayerMobileView extends StatelessWidget {
  const PrayerMobileView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final st = PrayerStats.compute(app);
    return MobileScroll(children: [
      MobileHeader(title: t('nav.prayer'), subtitle: _subtitle(app, st)),
      const FadeIn(child: PrayerHero()),
      const SizedBox(height: Nz.s4),
      FadeIn(index: 1, child: TutorialTarget(id: 'prayer.today', child: Panel(title: t('prayer.today'), child: const PrayerTodayList()))),
      const SizedBox(height: Nz.s4),
      const FadeIn(index: 2, child: TutorialTarget(id: 'prayer.nawafil', child: NawafilCard())),
      const SizedBox(height: Nz.s4),
      FadeIn(index: 2, child: PrayerKpis(stats: st)),
      const SizedBox(height: Nz.s4),
      PrayerPlacesCard(stats: st),
      const SizedBox(height: Nz.s4),
      PerPrayerBars(stats: st),
      const SizedBox(height: Nz.s4),
      PrayerWeekChart(stats: st),
      const SizedBox(height: Nz.s4),
      const PrayerMonthGrid(),
      const SizedBox(height: Nz.s4),
      const QadaCard(),
      const SizedBox(height: Nz.s4),
      const QiblaCard(),
      const SizedBox(height: Nz.s4),
      const MawaqitCard(),
    ]);
  }
}

class PrayerDesktopView extends StatelessWidget {
  const PrayerDesktopView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final st = PrayerStats.compute(app);
    return DesktopScroll(children: [
      PageTitle(title: t('nav.prayer'), subtitle: _subtitle(app, st)),
      const SizedBox(height: Nz.s5),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 6,
          child: Column(children: [
            const FadeIn(child: PrayerHero()),
            const SizedBox(height: Nz.s4),
            FadeIn(index: 1, child: TutorialTarget(id: 'prayer.today', child: Panel(title: t('prayer.today'), child: const PrayerTodayList()))),
            const SizedBox(height: Nz.s4),
            const TutorialTarget(id: 'prayer.nawafil', child: NawafilCard()),
          ]),
        ),
        const SizedBox(width: Nz.s4),
        Expanded(
          flex: 5,
          child: Column(children: [
            FadeIn(index: 1, child: PrayerKpis(stats: st)),
            const SizedBox(height: Nz.s4),
            PrayerPlacesCard(stats: st),
            const SizedBox(height: Nz.s4),
            PerPrayerBars(stats: st),
            const SizedBox(height: Nz.s4),
            PrayerWeekChart(stats: st),
          ]),
        ),
      ]),
      const SizedBox(height: Nz.s4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Expanded(flex: 6, child: PrayerMonthGrid()),
        const SizedBox(width: Nz.s4),
        Expanded(flex: 5, child: Column(children: const [QadaCard(), SizedBox(height: Nz.s4), QiblaCard(), SizedBox(height: Nz.s4), MawaqitCard()])),
      ]),
    ]);
  }
}
