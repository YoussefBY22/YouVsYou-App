import '../../ui/kit/kit.dart';

/// You vs You — duel with the ideal self.
class RivalPage extends StatelessWidget {
  const RivalPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => MobileScroll(children: [PageTitle(title: t('nav.rival'))]),
        desktop: (_) => DesktopScroll(children: [PageTitle(title: t('nav.rival'))]),
      );
}
