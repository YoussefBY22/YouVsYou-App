import '../../ui/kit/kit.dart';

/// Entry point of the Prayer section. Mobile and desktop designs live in separate widgets.
class PrayerPage extends StatelessWidget {
  const PrayerPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const PrayerMobileView(),
        desktop: (_) => const PrayerDesktopView(),
      );
}

class PrayerMobileView extends StatelessWidget {
  const PrayerMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.prayer'))]);
}

class PrayerDesktopView extends StatelessWidget {
  const PrayerDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.prayer'))]);
}
