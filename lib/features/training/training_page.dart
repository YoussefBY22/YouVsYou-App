import '../../ui/kit/kit.dart';
import 'training_logic.dart';
import 'training_widgets.dart';

/// Entry point of the Training section. Mobile and desktop designs live in separate widgets.
class TrainingPage extends StatelessWidget {
  const TrainingPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const TrainingMobileView(),
        desktop: (_) => const TrainingDesktopView(),
      );
}

String _subtitle(AppState app) {
  final w = weekSummary(app.workouts.all, startOfWeek(today()));
  return t('training.subtitle', {'n': w.sessions, 'h': fmtHm(w.total)});
}

class TrainingMobileView extends StatelessWidget {
  const TrainingMobileView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return MobileScroll(children: [
      MobileHeader(title: t('nav.training'), subtitle: _subtitle(app)),
      const FadeIn(child: StartHero()),
      const SizedBox(height: 12),
      const FadeIn(index: 1, child: ThisWeekPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 2, child: StreakPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 3, child: AvgRestPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 4, child: ActivityPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 5, child: WeeklyHoursPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 6, child: TypeMinutesPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 7, child: PrBoardPanel()),
      const SizedBox(height: 12),
      const FadeIn(index: 8, child: RecentSessionsPanel()),
      const SizedBox(height: 12),
      const Align(alignment: Alignment.centerLeft, child: ManageTypesLink()),
    ]);
  }
}

class TrainingDesktopView extends StatelessWidget {
  const TrainingDesktopView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return DesktopScroll(children: [
      PageTitle(title: t('nav.training'), subtitle: _subtitle(app), actions: const [ManageTypesLink(), StartButton()]),
      const SizedBox(height: 20),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 3,
          child: Column(children: const [
            FadeIn(child: ThisWeekPanel()),
            SizedBox(height: 16),
            FadeIn(index: 1, child: ActivityPanel()),
            SizedBox(height: 16),
            FadeIn(index: 2, child: WeeklyHoursPanel()),
            SizedBox(height: 16),
            FadeIn(index: 3, child: RecentSessionsPanel()),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(children: const [
            FadeIn(index: 1, child: StreakPanel()),
            SizedBox(height: 16),
            FadeIn(index: 2, child: AvgRestPanel()),
            SizedBox(height: 16),
            FadeIn(index: 3, child: TypeMinutesPanel()),
            SizedBox(height: 16),
            FadeIn(index: 4, child: PrBoardPanel()),
          ]),
        ),
      ]),
    ]);
  }
}
