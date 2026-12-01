import '../../ui/kit/kit.dart';
import 'goal_card.dart';
import 'goal_editor.dart';
import 'goal_progress.dart';

/// Detail page of one goal: why, linked items, milestones, history.
class GoalDetailPage extends StatelessWidget {
  final String goalId;
  const GoalDetailPage({super.key, required this.goalId});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final g = app.goals.byId(goalId);
    if (g == null) {
      return Scaffold(
        backgroundColor: c.canvas,
        body: Center(child: EmptyState(icon: Icons.flag_outlined, title: t('goals.gone'), action: NzButton(label: t('common.close'), kind: BtnKind.ghost, onTap: () => Navigator.of(context).maybePop()))),
      );
    }
    final lang = app.settings.lang;
    final color = paletteColor(g.color);
    final p = goalProgress(g, app);
    final wide = isDesktopLayout(context);

    final header = Panel(
      child: Row(children: [
        IconTile(iconKey: g.icon, color: color, size: 56),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.title, style: NzText.h2.copyWith(color: c.text)),
            const SizedBox(height: 4),
            Text(deadlineText(g, lang), style: NzText.small.copyWith(color: c.textMuted)),
            if (g.why.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(g.why, style: NzText.body.copyWith(color: c.textMuted)),
            ],
          ]),
        ),
        const SizedBox(width: 12),
        ProgressRing(value: p, size: 84, stroke: 8, color: g.done ? c.success : color),
      ]),
    );

    final numeric = g.target > 0
        ? Panel(
            title: t('goals.progress'),
            child: Column(children: [
              GoalStepper(goal: g, large: true),
              const SizedBox(height: 14),
              ProgressLine(value: p, height: 6, color: color),
            ]),
          )
        : null;

    final links = _links(context, g);
    final milestones = _milestones(context, g);
    final history = _history(context, g);

    final children = <Widget>[header, if (numeric != null) numeric, if (links != null) links, if (milestones != null) milestones, history];

    final body = wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [for (final w in [header, if (numeric != null) numeric, history]) Padding(padding: const EdgeInsets.only(bottom: Nz.s4), child: w)])),
            const SizedBox(width: Nz.s4),
            Expanded(child: Column(children: [for (final w in [if (links != null) links, if (milestones != null) milestones]) Padding(padding: const EdgeInsets.only(bottom: Nz.s4), child: w)])),
          ])
        : Column(children: [for (final w in children) Padding(padding: const EdgeInsets.only(bottom: Nz.s3), child: w)]);

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 120),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  NzIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  NzButton(label: g.done ? t('goals.reopen') : t('goals.markDone'), icon: Icons.check_rounded, kind: g.done ? BtnKind.ghost : BtnKind.solid, small: true, onTap: () {
                    g.done = !g.done;
                    app.goals.save(g);
                  }),
                  const SizedBox(width: 8),
                  NzButton(label: t('common.edit'), icon: Icons.edit_outlined, kind: BtnKind.ghost, small: true, onTap: () => showGoalEditor(context, goal: g)),
                ]),
                const SizedBox(height: Nz.s4),
                FadeIn(child: body),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _links(BuildContext context, Goal g) {
    final app = context.app;
    final rows = <Widget>[];
    for (final id in g.projectIds) {
      final pr = app.projects.byId(id);
      if (pr == null) continue;
      rows.add(_linkRow(context, Icons.folder_open_rounded, pr.name, projectProgress(pr, app.tasks.all), paletteColor(pr.color), Section.projects));
    }
    final to = today(), from = to.subtract(const Duration(days: 29));
    for (final id in g.habitIds) {
      final h = app.habits.byId(id);
      if (h == null) continue;
      rows.add(_linkRow(context, NzIcons.of(h.icon), h.name, habitRate(h, from, to), paletteColor(h.color), Section.habits, sub: t('goals.days30')));
    }
    final sg = app.savings.byId(g.savingsId);
    if (sg != null && sg.target > 0) {
      final saved = savedFor(app.txns.all, sg.id);
      rows.add(_linkRow(context, NzIcons.of(sg.icon), sg.name, saved / sg.target, paletteColor(sg.color), Section.budget,
          sub: '${money(saved, currency: app.settings.currency)} / ${money(sg.target, currency: app.settings.currency)}'));
    }
    if (rows.isEmpty) return null;
    return Panel(title: t('goals.links'), child: Column(children: rows));
  }

  Widget _linkRow(BuildContext context, IconData icon, String name, double v, Color color, Section s, {String? sub}) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.99,
      onTap: () => Nav.goTo(context, s),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          IconTile(icon: icon, color: color, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text))),
                Text(pct(v), style: NzText.smallStrong.copyWith(color: c.textMuted)),
              ]),
              if (sub != null) Text(sub, style: NzText.tiny.copyWith(color: c.textFaint)),
              const SizedBox(height: 6),
              ProgressLine(value: v, height: 4, color: color),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget? _milestones(BuildContext context, Goal g) {
    final c = NzColors.of(context);
    final app = context.app;
    final rows = <Widget>[];
    for (final id in g.projectIds) {
      final pr = app.projects.byId(id);
      if (pr == null || pr.milestones.isEmpty) continue;
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text(pr.name, style: NzText.tiny.copyWith(color: paletteColor(pr.color))),
      ));
      for (final m in pr.milestones) {
        rows.add(Pressable(
          scale: 0.99,
          onTap: () {
            m.done = !m.done;
            app.projects.save(pr);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              AnimatedContainer(
                duration: Nz.fast,
                width: 22,
                height: 22,
                decoration: BoxDecoration(shape: BoxShape.circle, color: m.done ? c.pillDone : Colors.transparent, border: Border.all(color: m.done ? c.pillDone : c.textFaint, width: 1.5)),
                child: m.done ? Icon(Icons.check_rounded, size: 14, color: c.pillDoneText) : null,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(m.title, style: NzText.body.copyWith(color: m.done ? c.textFaint : c.text, decoration: m.done ? TextDecoration.lineThrough : null))),
              if (m.date != null) Text(shortDate(m.date!, app.settings.lang), style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
        ));
      }
    }
    if (rows.isEmpty) return null;
    return Panel(title: t('goals.milestones'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows));
  }

  Widget _history(BuildContext context, Goal g) {
    final c = NzColors.of(context);
    final app = context.app;
    final lang = app.settings.lang;
    final ev = <(DateTime, String, IconData, bool)>[
      (g.createdAt, t('goals.hCreated'), Icons.flag_outlined, true),
    ];
    for (final id in g.projectIds) {
      final pr = app.projects.byId(id);
      if (pr == null) continue;
      for (final m in pr.milestones) {
        if (m.date != null) ev.add((m.date!, '${pr.name} · ${m.title}', Icons.flag_circle_outlined, m.done));
      }
    }
    if (g.deadline != null) ev.add((g.deadline!, t('goals.hDeadline'), Icons.event_rounded, g.done));
    ev.sort((a, b) => a.$1.compareTo(b.$1));
    return Panel(
      title: t('goals.history'),
      child: Column(children: [
        for (final (d, label, icon, done) in ev)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Icon(icon, size: 16, color: done ? c.success : c.textMuted),
              const SizedBox(width: 12),
              Expanded(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: NzText.body.copyWith(color: c.text))),
              Text('${shortDate(d, lang)} ${d.year}', style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
        if (g.done) _doneRow(c),
      ]),
    );
  }

  Widget _doneRow(NzColors c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(Icons.check_circle_rounded, size: 16, color: c.success),
          const SizedBox(width: 12),
          Text(t('goals.hDone'), style: NzText.bodyStrong.copyWith(color: c.success)),
        ]),
      );
}
