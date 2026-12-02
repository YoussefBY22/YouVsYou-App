import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'budget_page.dart';

class BudgetMobileView extends StatefulWidget {
  const BudgetMobileView({super.key});
  @override
  State<BudgetMobileView> createState() => _BudgetMobileViewState();
}

class _BudgetMobileViewState extends State<BudgetMobileView> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    return MobileScroll(children: [
      MobileHeader(
        title: t('nav.budget'),
        subtitle: budgetSubtitle(context),
        actions: [NzIconButton(icon: Icons.add_rounded, size: 40, color: Colors.black, background: NzColors.of(context).accent, onTap: () => openNewTxn(context))],
      ),
      TutorialTarget(id: 'budget.tabs', child: SlidingTabs(tabs: budgetTabLabels(), index: _tab, expand: true, onChanged: (i) => setState(() => _tab = i))),
      const SizedBox(height: Nz.s4),
      budgetTabBody(_tab, wide: false),
    ]);
  }
}
