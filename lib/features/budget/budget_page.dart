import '../../ui/kit/kit.dart';

/// Entry point of the Budget section. Mobile and desktop designs live in separate widgets.
class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const BudgetMobileView(),
        desktop: (_) => const BudgetDesktopView(),
      );
}

class BudgetMobileView extends StatelessWidget {
  const BudgetMobileView({super.key});
  @override
  Widget build(BuildContext context) => MobileScroll(children: [PageTitle(title: t('nav.budget'))]);
}

class BudgetDesktopView extends StatelessWidget {
  const BudgetDesktopView({super.key});
  @override
  Widget build(BuildContext context) => DesktopScroll(children: [PageTitle(title: t('nav.budget'))]);
}
