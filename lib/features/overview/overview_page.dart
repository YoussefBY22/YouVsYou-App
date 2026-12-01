import '../../ui/kit/kit.dart';

/// Entry point of the Overview section. Mobile and desktop designs live in separate widgets.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const OverviewMobileView(),
        desktop: (_) => const OverviewDesktopView(),
      );
}

class OverviewMobileView extends StatelessWidget {
  const OverviewMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.overview'))]);
}

class OverviewDesktopView extends StatelessWidget {
  const OverviewDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.overview'))]);
}
