import '../../ui/kit/kit.dart';

/// Entry point of the Training section. Mobile and desktop designs live in separate widgets.
class TrainingPage extends StatelessWidget {
  const TrainingPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const TrainingMobileView(),
        desktop: (_) => const TrainingDesktopView(),
      );
}

class TrainingMobileView extends StatelessWidget {
  const TrainingMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.training'))]);
}

class TrainingDesktopView extends StatelessWidget {
  const TrainingDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.training'))]);
}
