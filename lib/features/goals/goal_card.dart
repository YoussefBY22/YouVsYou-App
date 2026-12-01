import '../../ui/kit/kit.dart';
import 'goal_detail.dart';
import 'goal_progress.dart';

/// Round +/- stepper for numeric goals.
class GoalStepper extends StatelessWidget {
  final Goal goal;
  final bool large;
  const GoalStepper({super.key, required this.goal, this.large = false});

  void _bump(BuildContext context, double dir) {
    final step = goalStep(goal);
    goal.current = (goal.current + dir * step).clamp(0, double.infinity).toDouble();
    context.appRead.goals.save(goal);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      NzIconButton(icon: Icons.remove_rounded, size: large ? 38 : 30, onTap: () => _bump(context, -1)),
      SizedBox(
        width: large ? 110 : 84,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(fmtNum(goal.current), style: NzText.number(large ? 24 : 18).copyWith(color: c.text)),
          Text('/ ${fmtNum(goal.target)} ${goal.unit}'.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textMuted)),
        ]),
      ),
      NzIconButton(icon: Icons.add_rounded, size: large ? 38 : 30, onTap: () => _bump(context, 1), background: c.pillDone, color: c.pillDoneText),
    ]);
  }
}

/// Linked item chips (projects, habits, savings) – max 3 + "+n".
class GoalLinkChips extends StatelessWidget {
  final Goal goal;
  const GoalLinkChips({super.key, required this.goal});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final items = <(IconData, String)>[
      for (final id in goal.projectIds)
        if (app.projects.byId(id) != null) (Icons.folder_open_rounded, app.projects.byId(id)!.name),
      for (final id in goal.habitIds)
        if (app.habits.byId(id) != null) (Icons.local_fire_department_rounded, app.habits.byId(id)!.name),
      if (app.savings.byId(goal.savingsId) != null) (Icons.savings_rounded, app.savings.byId(goal.savingsId)!.name),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final shown = items.take(3).toList();
    Widget chip(IconData i, String s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 12, color: c.textMuted),
            const SizedBox(width: 4),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 110), child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textMuted))),
          ]),
        );
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final (i, s) in shown) chip(i, s),
      if (items.length > 3) chip(Icons.more_horiz_rounded, '+${items.length - 3}'),
    ]);
  }
}

String deadlineText(Goal g, String lang) =>
    g.deadline == null ? horizonLabel(g.horizon) : '${horizonLabel(g.horizon)} · ${relativeDay(g.deadline!, lang)}';

class GoalCard extends StatelessWidget {
  final Goal goal;
  const GoalCard({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final color = paletteColor(goal.color);
    final p = goalProgress(goal, app);
    final overdue = !goal.done && goal.deadline != null && dateOnly(goal.deadline!).isBefore(today());
    return Opacity(
      opacity: goal.done ? 0.7 : 1,
      child: Panel(
        onTap: () => Nav.push(context, GoalDetailPage(goalId: goal.id)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconTile(iconKey: goal.icon, color: color, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(goal.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: NzText.h3.copyWith(color: c.text)),
                const SizedBox(height: 3),
                Text(deadlineText(goal, app.settings.lang), style: NzText.small.copyWith(color: overdue ? c.danger : c.textMuted)),
              ]),
            ),
            const SizedBox(width: 8),
            ProgressRing(
              value: p,
              size: 52,
              stroke: 5,
              color: goal.done ? c.success : color,
              center: goal.done ? Icon(Icons.check_rounded, size: 20, color: c.success) : null,
            ),
          ]),
          if (goal.target > 0 && !goal.done) ...[
            const SizedBox(height: 14),
            Center(child: GoalStepper(goal: goal)),
          ],
          if (goal.projectIds.isNotEmpty || goal.habitIds.isNotEmpty || goal.savingsId != null) ...[
            const SizedBox(height: 12),
            GoalLinkChips(goal: goal),
          ],
        ]),
      ),
    );
  }
}
