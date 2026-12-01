import '../../ui/kit/kit.dart';
import 'goal_card.dart';
import 'goal_editor.dart';
import 'goal_progress.dart';

/// Entry point of the Goals section. Mobile and desktop designs live in separate widgets.
class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const GoalsMobileView(),
        desktop: (_) => const GoalsDesktopView(),
      );
}

List<Goal> _filtered(AppState app, int filter) {
  final all = app.goals.all;
  if (filter == 0) return sortGoals(all);
  return sortGoals(all.where((g) => g.horizon.index == filter - 1));
}

String _subtitle(AppState app) {
  final all = app.goals.all;
  final active = all.where((g) => !g.done).length;
  final done = all.length - active;
  return t('goals.subtitle', {'a': active, 'd': done});
}

List<String> _tabs() => [t('common.all'), ...GoalHorizon.values.map(horizonLabel)];

Widget _empty(BuildContext context) => EmptyState(
      icon: Icons.flag_outlined,
      title: t('goals.empty'),
      body: t('goals.emptyBody'),
      action: NzButton(label: t('goals.new'), icon: Icons.add_rounded, onTap: () => showGoalEditor(context)),
    );

class GoalsDesktopView extends StatefulWidget {
  const GoalsDesktopView({super.key});
  @override
  State<GoalsDesktopView> createState() => _GoalsDesktopViewState();
}

class _GoalsDesktopViewState extends State<GoalsDesktopView> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final goals = _filtered(app, _filter);
    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.goals'),
        subtitle: _subtitle(app),
        actions: [NzButton(label: t('goals.new'), icon: Icons.add_rounded, onTap: () => showGoalEditor(context))],
      ),
      const SizedBox(height: Nz.s4),
      Align(alignment: Alignment.centerLeft, child: SlidingTabs(tabs: _tabs(), index: _filter, onChanged: (i) => setState(() => _filter = i))),
      const SizedBox(height: Nz.s4),
      if (goals.isEmpty)
        Panel(child: Center(child: _empty(context)))
      else
        LayoutBuilder(builder: (context, box) {
          final cols = box.maxWidth >= 1100 ? 3 : (box.maxWidth >= 700 ? 2 : 1);
          const gap = Nz.s4;
          final w = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (var i = 0; i < goals.length; i++)
              SizedBox(width: w, child: FadeIn(index: i, child: GoalCard(key: ValueKey(goals[i].id), goal: goals[i]))),
          ]);
        }),
    ]);
  }
}

class GoalsMobileView extends StatefulWidget {
  const GoalsMobileView({super.key});
  @override
  State<GoalsMobileView> createState() => _GoalsMobileViewState();
}

class _GoalsMobileViewState extends State<GoalsMobileView> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final goals = _filtered(app, _filter);
    return MobileScroll(children: [
      MobileHeader(
        title: t('nav.goals'),
        subtitle: _subtitle(app),
        actions: [NzIconButton(icon: Icons.add_rounded, size: 40, background: NzColors.of(context).accent, color: Colors.black, onTap: () => showGoalEditor(context))],
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: SlidingTabs(tabs: _tabs(), index: _filter, onChanged: (i) => setState(() => _filter = i)),
      ),
      const SizedBox(height: Nz.s4),
      if (goals.isEmpty) _empty(context),
      for (var i = 0; i < goals.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: Nz.s3),
          child: FadeIn(index: i, child: GoalCard(key: ValueKey(goals[i].id), goal: goals[i])),
        ),
    ]);
  }
}
