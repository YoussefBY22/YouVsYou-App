import '../../ui/kit/kit.dart';
import 'txn_editor.dart';
import 'widgets/overview.dart';
import 'widgets/plan.dart';
import 'widgets/savings.dart';
import 'widgets/transactions.dart';
import 'budget_desktop.dart';
import 'budget_mobile.dart';

/// Entry point of the Budget section. Mobile and desktop designs live in separate widgets.
class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const BudgetMobileView(),
        desktop: (_) => const BudgetDesktopView(),
      );
}

/// Tab labels shared by both layouts.
List<String> budgetTabLabels() => [t('budget.tab.overview'), t('budget.tab.transactions'), t('budget.tab.savings'), t('budget.tab.plan')];

/// Body of the selected tab (animated cross-fade).
Widget budgetTabBody(int index, {required bool wide}) => AnimatedSwitcher(
      duration: Nz.med,
      switchInCurve: Nz.ease,
      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
      child: KeyedSubtree(
        key: ValueKey('budget-tab-$index-$wide'),
        child: switch (index) {
          0 => OverviewTab(wide: wide),
          1 => TransactionsTab(wide: wide),
          2 => SavingsTab(wide: wide),
          _ => PlanTab(wide: wide),
        },
      ),
    );

/// "1 Dec – 31 Dec · 12 days left"
String budgetSubtitle(BuildContext context) {
  final app = context.app;
  final p = app.currentBudgetPeriod;
  final lang = app.settings.lang;
  final left = p.$2.difference(today()).inDays + 1;
  return '${shortDate(p.$1, lang)} – ${shortDate(p.$2, lang)}  ·  ${t('budget.daysLeft', {'n': left < 0 ? 0 : left})}';
}

void openNewTxn(BuildContext context) => showTxnEditor(context);
