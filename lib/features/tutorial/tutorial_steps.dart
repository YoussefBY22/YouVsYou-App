import '../../state/app_state.dart';
import '../../ui/shell/nav.dart';

/// info = read only (grey dashed ring) · tap = touch the highlighted element (amber ring)
/// · act = do something real in the app; the step goes on by itself when it is done.
enum TKind { info, tap, act }

enum TLayout { both, mobile, desktop }

/// One step, declared as data. Text keys: 'tuto.<id>.t' (title) and 'tuto.<id>.b' (body).
class TStep {
  final String module;
  final String id;
  final List<String> targets; // first one visible on screen is used
  final TKind kind;
  final Section? section; // shown before the step
  final TLayout only;
  final int Function(AppState app)? counter; // act: done when this number changes
  const TStep(this.module, this.id, {this.targets = const [], this.kind = TKind.info, this.section, this.only = TLayout.both, this.counter});
}

/// Modules in the order of the full tour. 'xp' is always last: it explains XP and gives the reward.
const tutorialModules = ['start', 'home', 'tasks', 'projects', 'budget', 'work', 'rival', 'prayer', 'xp'];

/// XP given the first time a module is finished, and once for the whole tour.
const xpPerModule = 20;
const xpWholeTour = 100;

int _tasksDoneToday(AppState app) {
  final d = DateTime.now();
  return app.tasks.all.where((t) => t.isDoneOn(DateTime(d.year, d.month, d.day))).length;
}

final tutorialSteps = <TStep>[
  // ── getting around
  const TStep('start', 'welcome'),
  const TStep('start', 'mHome', targets: ['nav.home'], only: TLayout.mobile, section: Section.overview),
  const TStep('start', 'mTasks', targets: ['nav.tasks'], only: TLayout.mobile),
  const TStep('start', 'mAdd', targets: ['nav.add'], only: TLayout.mobile),
  const TStep('start', 'mBudget', targets: ['nav.budget'], only: TLayout.mobile),
  const TStep('start', 'mMenu', targets: ['nav.menu'], only: TLayout.mobile),
  const TStep('start', 'dSide', targets: ['side.nav'], only: TLayout.desktop, section: Section.overview),
  const TStep('start', 'dSearch', targets: ['top.search'], only: TLayout.desktop),
  const TStep('start', 'dNew', targets: ['top.new'], only: TLayout.desktop),
  const TStep('start', 'dSync', targets: ['top.sync'], only: TLayout.desktop),
  // ── home
  const TStep('home', 'score', targets: ['home.score'], only: TLayout.mobile, section: Section.overview),
  const TStep('home', 'race', targets: ['home.race', 'race.card'], section: Section.overview),
  const TStep('home', 'left', targets: ['home.left', 'home.budget'], section: Section.overview),
  const TStep('home', 'chips', targets: ['home.chips'], only: TLayout.mobile),
  // ── tasks
  const TStep('tasks', 'goTasks', targets: ['nav.tasks'], kind: TKind.tap, only: TLayout.mobile, section: Section.overview),
  const TStep('tasks', 'tabs', targets: ['tasks.tabs'], section: Section.tasks),
  const TStep('tasks', 'add', targets: ['tasks.add'], section: Section.tasks),
  const TStep('tasks', 'swipe', only: TLayout.mobile, section: Section.tasks),
  TStep('tasks', 'tick', kind: TKind.act, section: Section.tasks, counter: _tasksDoneToday),
  // ── projects
  const TStep('projects', 'voice', targets: ['projects.voice'], section: Section.projects),
  const TStep('projects', 'phases', targets: ['projects.new'], section: Section.projects),
  // ── budget
  const TStep('budget', 'goBudget', targets: ['nav.budget'], kind: TKind.tap, only: TLayout.mobile, section: Section.overview),
  const TStep('budget', 'tabs', targets: ['budget.tabs'], section: Section.budget),
  const TStep('budget', 'range', targets: ['budget.range'], section: Section.budget),
  const TStep('budget', 'money', section: Section.budget),
  // ── work
  const TStep('work', 'status', targets: ['work.status'], section: Section.work),
  const TStep('work', 'commit', targets: ['work.commitments'], section: Section.work),
  // ── best version
  const TStep('rival', 'duel', targets: ['rival.hero'], section: Section.rival),
  const TStep('rival', 'race', targets: ['race.card'], section: Section.rival),
  // ── prayer (bonus)
  const TStep('prayer', 'mark', targets: ['prayer.row', 'prayer.today'], section: Section.prayer),
  const TStep('prayer', 'nawafil', targets: ['prayer.nawafil'], section: Section.prayer),
  // ── XP and the reward
  const TStep('xp', 'level', targets: ['home.avatar', 'top.avatar'], section: Section.overview),
  const TStep('xp', 'rules'),
];

List<TStep> stepsFor(Iterable<String> modules, {required bool desktop}) => [
      for (final m in tutorialModules)
        if (modules.contains(m))
          for (final s in tutorialSteps)
            if (s.module == m && (s.only == TLayout.both || (s.only == TLayout.desktop) == desktop)) s,
    ];

/// Rough number of steps of a module (for the picker).
int stepCount(String module, {required bool desktop}) => stepsFor([module], desktop: desktop).length;
