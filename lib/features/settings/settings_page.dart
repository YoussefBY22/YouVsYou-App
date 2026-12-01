import '../../ui/kit/kit.dart';

/// Entry point of the Settings section. Mobile and desktop designs live in separate widgets.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const SettingsMobileView(),
        desktop: (_) => const SettingsDesktopView(),
      );
}

class SettingsMobileView extends StatelessWidget {
  const SettingsMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.settings'))]);
}

class SettingsDesktopView extends StatelessWidget {
  const SettingsDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.settings'))]);
}
