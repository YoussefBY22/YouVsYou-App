import 'package:flutter/services.dart';

import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import 'common.dart';
import 'forms.dart';

/// Plan tab: monthly budget & salary day, category limits, recurring rules, categories.
class PlanTab extends StatelessWidget {
  final bool wide;
  const PlanTab({super.key, required this.wide});
  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: Nz.s3);
    const budget = _BudgetPanel();
    const limits = _LimitsPanel();
    const rules = _RulesPanel();
    const cats = _CategoriesPanel();
    if (!wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FadeIn(child: budget),
        gap,
        FadeIn(index: 1, child: rules),
        gap,
        FadeIn(index: 2, child: limits),
        gap,
        FadeIn(index: 3, child: cats),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FadeIn(child: budget), gap, FadeIn(index: 2, child: limits)])),
      const SizedBox(width: Nz.s4),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FadeIn(index: 1, child: rules), gap, FadeIn(index: 3, child: cats)])),
    ]);
  }
}

// ───────────────────────────── Budget + salary day ─────────────────────────────

class _BudgetPanel extends StatelessWidget {
  const _BudgetPanel();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final s = app.settings;
    final period = app.currentBudgetPeriod;
    final lang = s.lang;
    final next = shiftPeriod(period, 1, s.monthStartDay);
    return Panel(
      title: t('budget.planBudget'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Pressable(
          onTap: () async {
            final v = await askAmount(context, title: t('budget.monthlyBudget'), initial: s.monthlyBudget);
            if (v != null) app.updateSettings((x) => x.monthlyBudget = v);
          },
          child: Container(
            padding: const EdgeInsets.all(Nz.s4),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('budget.monthlyBudget'), style: NzText.small.copyWith(color: c.textMuted)),
                  const SizedBox(height: 4),
                  AnimatedNumber(value: s.monthlyBudget, format: (v) => fmt(context, v), style: NzText.number(30).copyWith(color: c.text)),
                  const SizedBox(height: 4),
                  Text(t('budget.perDayAllowance', {'v': fmt(context, s.monthlyBudget / periodLength(period))}), style: NzText.tiny.copyWith(color: c.textFaint)),
                ]),
              ),
              Icon(Icons.edit_rounded, size: 18, color: c.textMuted),
            ]),
          ),
        ),
        const SizedBox(height: Nz.s4),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('budget.salaryDay'), style: NzText.bodyStrong.copyWith(color: c.text)),
              const SizedBox(height: 2),
              Text(t('budget.salaryDayHint'), style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
          NzIconButton(icon: Icons.remove_rounded, size: 34, onTap: s.monthStartDay <= 1 ? null : () => app.updateSettings((x) => x.monthStartDay = (x.monthStartDay - 1).clamp(1, 28))),
          SizedBox(width: 44, child: Center(child: AnimatedSwitcher(duration: Nz.fast, child: Text('${s.monthStartDay}', key: ValueKey(s.monthStartDay), style: NzText.number(22).copyWith(color: c.text))))),
          NzIconButton(icon: Icons.add_rounded, size: 34, onTap: s.monthStartDay >= 28 ? null : () => app.updateSettings((x) => x.monthStartDay = (x.monthStartDay + 1).clamp(1, 28))),
        ]),
        const SizedBox(height: Nz.s3),
        Wrap(spacing: 8, runSpacing: 6, children: [
          StatusChip(label: '${t('budget.current')}  ${shortDate(period.$1, lang)} – ${shortDate(period.$2, lang)}', color: c.accent),
          StatusChip(label: '${t('budget.next')}  ${shortDate(next.$1, lang)} – ${shortDate(next.$2, lang)}', color: c.textMuted),
        ]),
      ]),
    );
  }
}

// ───────────────────────────── Category limits ─────────────────────────────

class _LimitsPanel extends StatelessWidget {
  const _LimitsPanel();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final cats = app.categories.all.where((x) => x.kind == TxnType.expense && !x.archived).toList()..sort((a, b) => a.order.compareTo(b.order));
    final allocated = cats.fold(0.0, (s, x) => s + x.monthlyLimit);
    final budget = app.settings.monthlyBudget;
    final over = budget > 0 && allocated > budget;
    return Panel(
      title: t('budget.limits'),
      subtitle: t('budget.limitsHint'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(t('budget.allocated', {'a': fmt(context, allocated), 'b': fmt(context, budget)}), style: NzText.smallStrong.copyWith(color: over ? c.danger : c.textMuted))),
        ]),
        const SizedBox(height: 6),
        ProgressLine(value: budget <= 0 ? 0 : allocated / budget, color: over ? c.danger : null, height: 5),
        const SizedBox(height: Nz.s3),
        for (final x in cats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              IconTile(iconKey: x.icon, color: catColor(x), size: 34),
              const SizedBox(width: Nz.s3),
              Expanded(child: Text(catLabel(x), maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text))),
              _LimitField(key: ValueKey('${x.id}-${x.monthlyLimit}'), category: x),
            ]),
          ),
      ]),
    );
  }
}

class _LimitField extends StatefulWidget {
  final TxnCategory category;
  const _LimitField({super.key, required this.category});
  @override
  State<_LimitField> createState() => _LimitFieldState();
}

class _LimitFieldState extends State<_LimitField> {
  late final TextEditingController _ctl = TextEditingController(text: amountText(widget.category.monthlyLimit));
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  void _commit() {
    final v = parseAmount(_ctl.text);
    if (v == widget.category.monthlyLimit) return;
    final app = context.appRead;
    widget.category.monthlyLimit = v;
    app.categories.save(widget.category);
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return SizedBox(
      width: 108,
      child: TextField(
        controller: _ctl,
        focusNode: _focus,
        textAlign: TextAlign.right,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        style: NzText.bodyStrong.copyWith(color: c.text),
        cursorColor: c.accent,
        onSubmitted: (_) => _commit(),
        decoration: InputDecoration(
          hintText: t('budget.noLimit'),
          suffixText: currencySymbol(context.app.settings.currency),
          suffixStyle: NzText.small.copyWith(color: c.textMuted),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        ),
      ),
    );
  }
}

// ───────────────────────────── Recurring ─────────────────────────────

class _RulesPanel extends StatelessWidget {
  const _RulesPanel();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final lang = app.settings.lang;
    final period = app.currentBudgetPeriod;
    double inPeriod(RecurringRule r) => r.amount * occurrencesIn(r, period.$1, period.$2);
    final rules = [...app.recurring.all]..sort((a, b) {
        if (a.type != b.type) return a.type == TxnType.income ? -1 : 1;
        return inPeriod(b).compareTo(inPeriod(a));
      });
    final inc = rules.where((r) => r.active && r.type == TxnType.income).fold(0.0, (s, r) => s + inPeriod(r));
    final out = rules.where((r) => r.active && r.type == TxnType.expense).fold(0.0, (s, r) => s + inPeriod(r));
    return Panel(
      title: t('budget.recurring'),
      subtitle: t('budget.recurringHint'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: _Pair(label: t('budget.expectedIncome'), value: fmt(context, inc), color: c.success)),
          const SizedBox(width: Nz.s2),
          Expanded(child: _Pair(label: t('budget.fixedCosts'), value: fmt(context, out))),
        ]),
        const SizedBox(height: Nz.s3),
        if (rules.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: Nz.s3), child: Text(t('budget.noRules'), style: NzText.small.copyWith(color: c.textMuted), textAlign: TextAlign.center)),
        for (final r in rules)
          Pressable(
            scale: 0.99,
            onTap: () => showRuleEditor(context, rule: r),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Opacity(
                opacity: r.active ? 1 : 0.5,
                child: Row(children: [
                  IconTile(iconKey: app.categoryOf(r.categoryId)?.icon ?? 'subscription', color: catColor(app.categoryOf(r.categoryId)), size: 36),
                  const SizedBox(width: Nz.s3),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text)),
                      Text(
                        r.period == Period.monthly
                            ? t('budget.monthlyOnDay', {'d': r.day})
                            : t('budget.weeklyCount', {'d': weekdayName(r.day.clamp(1, 7), lang), 'n': occurrencesIn(r, period.$1, period.$2), 'a': fmt(context, r.amount), 't': fmt(context, inPeriod(r))}),
                        style: NzText.small.copyWith(color: c.textMuted),
                      ),
                    ]),
                  ),
                  Text(fmt(context, r.type == TxnType.income ? r.amount : -r.amount, sign: r.type == TxnType.income), style: NzText.number(15, w: FontWeight.w500).copyWith(color: r.type == TxnType.income ? c.success : c.text)),
                  const SizedBox(width: 4),
                  Switch(value: r.active, onChanged: (v) {
                    r.active = v;
                    app.recurring.save(r);
                  }),
                ]),
              ),
            ),
          ),
        const SizedBox(height: Nz.s2),
        Row(children: [
          Expanded(child: NzButton(label: t('budget.addIncomeRule'), icon: Icons.add_rounded, kind: BtnKind.solid, small: true, expand: true, onTap: () => showRuleEditor(context, type: TxnType.income))),
          const SizedBox(width: Nz.s2),
          Expanded(child: NzButton(label: t('budget.addCostRule'), icon: Icons.add_rounded, kind: BtnKind.ghost, small: true, expand: true, onTap: () => showRuleEditor(context, type: TxnType.expense))),
        ]),
      ]),
    );
  }
}

class _Pair extends StatelessWidget {
  final String label, value;
  final Color? color;
  const _Pair({required this.label, required this.value, this.color});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.tiny.copyWith(color: c.textMuted)),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: NzText.number(17).copyWith(color: color ?? c.text))),
      ]),
    );
  }
}

// ───────────────────────────── Categories ─────────────────────────────

class _CategoriesPanel extends StatelessWidget {
  const _CategoriesPanel();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    List<TxnCategory> of(TxnType k) => app.categories.all.where((x) => x.kind == k).toList()
      ..sort((a, b) {
        if (a.archived != b.archived) return a.archived ? 1 : -1;
        return a.order.compareTo(b.order);
      });
    Widget group(String title, TxnType kind) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel(title, trailing: NzButton(label: t('common.add'), icon: Icons.add_rounded, small: true, kind: BtnKind.ghost, onTap: () => showCategoryEditor(context, kind: kind))),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final x in of(kind))
              Pressable(
                onTap: () => showCategoryEditor(context, category: x),
                child: Opacity(
                  opacity: x.archived ? 0.45 : 1,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                    decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(NzIcons.of(x.icon), size: 16, color: catColor(x)),
                      const SizedBox(width: 6),
                      Text(catLabel(x), style: NzText.smallStrong.copyWith(color: c.text)),
                      if (x.archived) ...[const SizedBox(width: 6), Icon(Icons.archive_outlined, size: 13, color: c.textMuted)],
                    ]),
                  ),
                ),
              ),
          ]),
        ]);
    return Panel(
      title: t('budget.categories'),
      subtitle: t('budget.categoriesHint'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        group(t('budget.type.expense'), TxnType.expense),
        const SizedBox(height: Nz.s3),
        group(t('budget.type.income'), TxnType.income),
      ]),
    );
  }
}
