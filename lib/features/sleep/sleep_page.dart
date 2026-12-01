import '../../ui/kit/kit.dart';

/// Entry point of the Sleep section. Mobile and desktop designs live in separate widgets.
class SleepPage extends StatelessWidget {
  const SleepPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const SleepMobileView(),
        desktop: (_) => const SleepDesktopView(),
      );
}

class SleepMobileView extends StatelessWidget {
  const SleepMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.sleep'))]);
}

class SleepDesktopView extends StatelessWidget {
  const SleepDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.sleep'))]);
}
