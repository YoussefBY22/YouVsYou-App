import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'budget_page.dart';

class BudgetDesktopView extends StatefulWidget {
  const BudgetDesktopView({super.key});
  @override
  State<BudgetDesktopView> createState() => _BudgetDesktopViewState();
}

class _BudgetDesktopViewState extends State<BudgetDesktopView> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.budget'),
        subtitle: budgetSubtitle(context),
        actions: [NzButton(label: t('budget.newTxn'), icon: Icons.add_rounded, onTap: () => openNewTxn(context))],
      ),
      const SizedBox(height: Nz.s4),
      Align(alignment: Alignment.centerLeft, child: TutorialTarget(id: 'budget.tabs', child: SlidingTabs(tabs: budgetTabLabels(), index: _tab, onChanged: (i) => setState(() => _tab = i)))),
      const SizedBox(height: Nz.s4),
      budgetTabBody(_tab, wide: true),
    ]);
  }
}
