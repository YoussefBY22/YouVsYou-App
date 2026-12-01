import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import 'common.dart';
import 'forms.dart';

/// Savings tab: net kept, savings goals, investments.
class SavingsTab extends StatelessWidget {
  final bool wide;
  const SavingsTab({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final txns = app.txns.all;
    final period = app.currentBudgetPeriod;
    final sum = summarize(txns, period.$1, period.$2);
    final goals = app.savings.all.where((g) => !g.isInvestment && !g.archived).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final invs = app.savings.all.where((g) => g.isInvestment && !g.archived).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final archived = app.savings.all.where((g) => g.archived).toList();
    final totalSaved = goals.fold(0.0, (s, g) => s + savedFor(txns, g.id));
    final totalInvested = invs.fold(0.0, (s, g) => s + savedFor(txns, g.id));

    final net = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Overline(t('budget.netKept')),
        const SizedBox(height: 8),
        AnimatedNumber(value: sum.net, format: (v) => fmt(context, v), style: NzText.number(38).copyWith(color: sum.net < 0 ? c.danger : c.text)),
        const SizedBox(height: 4),
        Text(t('budget.netKeptHint'), style: NzText.small.copyWith(color: c.textMuted)),
        const SizedBox(height: Nz.s4),
        _FlowBar(sum: sum),
        const SizedBox(height: Nz.s3),
        Wrap(spacing: Nz.s4, runSpacing: Nz.s2, children: [
          _Legend(color: c.pillDone, label: t('budget.income'), value: fmt(context, sum.income)),
          _Legend(color: c.bronze, label: t('budget.spent'), value: fmt(context, sum.expenses)),
          _Legend(color: c.info, label: t('budget.saved'), value: fmt(context, sum.saving)),
          _Legend(color: c.accent, label: t('budget.invested'), value: fmt(context, sum.investment)),
        ]),
      ]),
    );

    Widget grid(List<SavingsGoal> list) => LayoutBuilder(builder: (context, box) {
          final cols = box.maxWidth > 640 ? 2 : 1;
          final w = (box.maxWidth - Nz.s3 * (cols - 1)) / cols;
          return Wrap(spacing: Nz.s3, runSpacing: Nz.s3, children: [
            for (var i = 0; i < list.length; i++) SizedBox(width: w, child: FadeIn(index: i, child: GoalCard(goal: list[i], txns: txns))),
          ]);
        });

    final goalsSection = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(t('budget.savingsGoals'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (goals.isNotEmpty) Padding(padding: const EdgeInsets.only(right: 10), child: Text(fmt(context, totalSaved), style: NzText.smallStrong.copyWith(color: c.textMuted))),
        NzButton(label: t('budget.newGoal'), icon: Icons.add_rounded, small: true, kind: BtnKind.ghost, onTap: () => showGoalEditor(context)),
      ])),
      if (goals.isEmpty)
        Panel(child: EmptyState(icon: Icons.savings_rounded, title: t('budget.noGoals'), body: t('budget.noGoalsBody'), action: NzButton(label: t('budget.newGoal'), icon: Icons.add_rounded, onTap: () => showGoalEditor(context))))
      else
        grid(goals),
    ]);

    final invSection = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel(t('budget.investments'), trailing: NzButton(label: t('budget.newInvestment'), icon: Icons.add_rounded, small: true, kind: BtnKind.ghost, onTap: () => showGoalEditor(context, investment: true))),
      Panel(
        child: Row(children: [
          IconTile(iconKey: 'invest', color: c.accent, size: 44),
          const SizedBox(width: Nz.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('budget.totalInvested'), style: NzText.small.copyWith(color: c.textMuted)),
              AnimatedNumber(value: totalInvested, format: (v) => fmt(context, v), style: NzText.number(26).copyWith(color: c.text)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(fmt(context, sum.investment, sign: true), style: NzText.number(15).copyWith(color: c.accent)),
            Text(t('budget.thisPeriod'), style: NzText.tiny.copyWith(color: c.textMuted)),
          ]),
        ]),
      ),
      if (invs.isNotEmpty) ...[const SizedBox(height: Nz.s3), grid(invs)],
    ]);

    final archivedSection = archived.isEmpty
        ? const SizedBox.shrink()
        : Panel(
            title: t('budget.archived'),
            child: Column(children: [
              for (final g in archived)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    IconTile(iconKey: g.icon, color: paletteColor(g.color), size: 32),
                    const SizedBox(width: Nz.s3),
                    Expanded(child: Text(g.name, style: NzText.body.copyWith(color: c.textMuted))),
                    Text(fmt(context, savedFor(txns, g.id)), style: NzText.small.copyWith(color: c.textMuted)),
                    const SizedBox(width: 8),
                    NzIconButton(icon: Icons.unarchive_rounded, size: 30, tooltip: t('budget.restore'), onTap: () {
                      g.archived = false;
                      app.savings.save(g);
                    }),
                  ]),
                ),
            ]),
          );

    const gap = SizedBox(height: Nz.s4);
    if (!wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FadeIn(child: net), gap, goalsSection, gap, invSection, if (archived.isNotEmpty) ...[gap, archivedSection]]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 380, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FadeIn(child: net), gap, invSection, if (archived.isNotEmpty) ...[gap, archivedSection]])),
      const SizedBox(width: Nz.s4),
      Expanded(child: goalsSection),
    ]);
  }
}

class _FlowBar extends StatelessWidget {
  final PeriodSummary sum;
  const _FlowBar({required this.sum});
  @override
  Widget build(BuildContext context) {
    final kept = sum.net > 0 ? sum.net : 0.0;
    return PillBar(height: 26, segments: [
      PillSeg(sum.expenses, PillTone.moving, label: ''),
      PillSeg(sum.saving, PillTone.waiting, label: ''),
      PillSeg(sum.investment, PillTone.accent, label: ''),
      PillSeg(kept, PillTone.done, label: ''),
    ]);
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label, value;
  const _Legend({required this.color, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text('$label ', style: NzText.small.copyWith(color: c.textMuted)),
      Text(value, style: NzText.smallStrong.copyWith(color: c.text)),
    ]);
  }
}

/// Savings goal / investment card with ring, amounts, deadline, monthly need and contribute.
class GoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final List<Txn> txns;
  const GoalCard({super.key, required this.goal, required this.txns});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final saved = savedFor(txns, goal.id);
    final hasTarget = goal.target > 0;
    final ratio = hasTarget ? saved / goal.target : 0.0;
    final need = monthlyNeeded(goal.target, saved, goal.deadline);
    final color = paletteColor(goal.color);
    final done = hasTarget && saved >= goal.target;
    return Panel(
      onTap: () => showGoalEditor(context, goal: goal),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ProgressRing(
            value: ratio,
            size: 64,
            stroke: 6,
            color: color,
            center: hasTarget ? null : Icon(NzIcons.of(goal.icon), size: 22, color: color),
            showPercent: hasTarget,
          ),
          const SizedBox(width: Nz.s4),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(goal.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.h3.copyWith(color: c.text)),
              const SizedBox(height: 4),
              Text(hasTarget ? '${fmt(context, saved)} / ${fmt(context, goal.target)}' : fmt(context, saved), style: NzText.number(15, w: FontWeight.w500).copyWith(color: c.textMuted)),
              const SizedBox(height: 6),
              Wrap(spacing: 10, runSpacing: 2, children: [
                if (goal.deadline != null) MetaItem(icon: Icons.event_rounded, text: shortDate(goal.deadline!, lang)),
                if (done) MetaItem(icon: Icons.check_circle_rounded, text: t('budget.reached'), color: c.success) else if (need > 0) MetaItem(icon: Icons.trending_up_rounded, text: t('budget.perMonth', {'v': fmt(context, need)}), color: c.accent),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: Nz.s3),
        NzButton(label: t('budget.contribute'), icon: Icons.add_rounded, kind: BtnKind.solid, small: true, expand: true, onTap: () => contributeTo(context, goal)),
      ]),
    );
  }
}
