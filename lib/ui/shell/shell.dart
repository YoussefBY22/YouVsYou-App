import '../../features/tutorial/tutorial_controller.dart';
import '../../features/tutorial/tutorial_target.dart';
import '../../features/tutorial/tutorial_ui.dart';
import 'dart:async';

import '../../data/sync/sync_engine.dart';
import '../../features/work/work_page.dart';
import '../../features/budget/budget_page.dart';
import '../../features/calendar/calendar_page.dart';
import '../../features/goals/goals_page.dart';
import '../../features/habits/habits_page.dart';
import '../../features/overview/overview_page.dart';
import '../../features/prayer/prayer_page.dart';
import '../../features/projects/projects_page.dart';
import '../../features/rival/rival_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/sleep/sleep_page.dart';
import '../../features/tasks/tasks_page.dart';
import '../../features/training/training_page.dart';
import '../kit/kit.dart';
import 'quick_add.dart';
import 'search.dart';

Widget pageFor(Section s) => switch (s) {
      Section.overview => const OverviewPage(),
      Section.rival => const RivalPage(),
      Section.tasks => const TasksPage(),
      Section.projects => const ProjectsPage(),
      Section.calendar => const CalendarPage(),
      Section.habits => const HabitsPage(),
      Section.goals => const GoalsPage(),
      Section.training => const TrainingPage(),
      Section.prayer => const PrayerPage(),
      Section.budget => const BudgetPage(),
      Section.sleep => const SleepPage(),
      Section.settings => const SettingsPage(),
      Section.work => const WorkPage(),
    };

/// Root layout: sidebar + top bar on desktop, header + bottom bar on mobile.
/// Each section gets its own nested Navigator so detail pages keep the chrome.
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  Section _section = Section.overview;
  final Map<Section, GlobalKey<NavigatorState>> _navKeys = {for (final s in Section.values) s: GlobalKey<NavigatorState>()};
  StreamSubscription<String>? _actions;

  @override
  void initState() {
    super.initState();
    // widget / notification deep links: "open:prayer", "open:tasks"…
    TutorialController.instance.go = _go;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.appRead;
      if (!app.settings.tutorialPrompted) {
        app.updateSettings((s) => s.tutorialPrompted = true);
        showTutorialWelcome(context);
      }
    });
    _actions = context.appRead.platform.actions.listen((a) {
      if (a.startsWith('open:')) {
        final name = a.substring(5);
        for (final s in Section.values) {
          if (s.name == name) _go(s);
        }
      }
    });
  }

  @override
  void dispose() {
    _actions?.cancel();
    super.dispose();
  }

  void _go(Section s) {
    if (s == _section) {
      _navKeys[s]!.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() => _section = s);
  }

  Widget _content() {
    return Stack(children: [
      for (final s in Section.values)
        Offstage(
          offstage: s != _section,
          child: TickerMode(
            enabled: s == _section,
            child: _visited.contains(s) || s == _section
                ? Navigator(
                    key: _navKeys[s],
                    onGenerateRoute: (_) => PageRouteBuilder(pageBuilder: (_, __, ___) => pageFor(s), transitionDuration: Duration.zero),
                  )
                : const SizedBox(),
          ),
        ),
    ]);
  }

  final Set<Section> _visited = {Section.overview};

  @override
  Widget build(BuildContext context) {
    _visited.add(_section);
    final desktop = isDesktopLayout(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _navKeys[_section]!.currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_section != Section.overview) {
          setState(() => _section = Section.overview);
        }
      },
      child: Nav(
        current: _section,
        go: _go,
        currentNavigator: () => _navKeys[_section]!.currentState,
        child: desktop ? _DesktopFrame(section: _section, onGo: _go, child: _content()) : _MobileFrame(section: _section, onGo: _go, child: _content()),
      ),
    );
  }
}

// ─────────────────────────────── Desktop ───────────────────────────────

class _DesktopFrame extends StatelessWidget {
  final Section section;
  final ValueChanged<Section> onGo;
  final Widget child;
  const _DesktopFrame({required this.section, required this.onGo, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TutorialTarget(id: 'side.nav', child: _Sidebar(section: section, onGo: onGo)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(children: [
                const _TopBar(),
                const SizedBox(height: 8),
                Expanded(child: child),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final Section section;
  final ValueChanged<Section> onGo;
  const _Sidebar({required this.section, required this.onGo});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final todayCount = app.todayTasks().where((t) => !t.isDoneOn(today())).length;
    final eventsToday = app.events.all.where((e) => e.occursOn(today())).length;
    int badge(Section s) => switch (s) {
          Section.tasks => todayCount,
          Section.calendar => eventsToday,
          _ => 0,
        };
    Widget group(String label, List<Section> items) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(12, 14, 12, 6), child: Overline(label)),
          for (final s in items) _NavItem(section: s, active: s == section, badge: badge(s), onTap: () => onGo(s)),
        ]);
    return SizedBox(
      width: 228,
      child: Column(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(color: c.sidebar, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.border)),
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // brand
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                child: Row(children: [
                  const BrandMark(size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t('app.name'), style: NzText.h3.copyWith(color: c.text)),
                      Text(app.settings.name, style: NzText.tiny.copyWith(color: c.textFaint)),
                    ]),
                  ),
                  NzIconButton(icon: Icons.lock_outline_rounded, size: 28, tooltip: t('shell.lock'), onTap: () => context.appRead.lock()),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    group(t('nav.group.workspace'), const [Section.overview, Section.rival, Section.tasks, Section.projects, Section.work, Section.calendar]),
                    group(t('nav.group.life'), const [Section.habits, Section.goals, Section.training, Section.prayer, Section.budget, Section.sleep]),
                  ]),
                ),
              ),
              _NavItem(section: Section.settings, active: section == Section.settings, onTap: () => onGo(Section.settings)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        const _SidebarLiveCard(),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final Section section;
  final bool active;
  final int badge;
  final VoidCallback onTap;
  const _NavItem({required this.section, required this.active, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.med,
        curve: Nz.ease,
        margin: const EdgeInsets.symmetric(vertical: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: active ? c.activeNav : Colors.transparent, borderRadius: BorderRadius.circular(Nz.r2)),
        child: Row(children: [
          Icon(section.icon, size: 17, color: active ? c.activeNavText : c.textMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(t(section.labelKey), style: NzText.bodyStrong.copyWith(color: active ? c.activeNavText : c.text))),
          if (badge > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: active ? c.activeNavText.withValues(alpha: 0.12) : c.panelAlt, borderRadius: BorderRadius.circular(10)),
              child: Text('$badge', style: NzText.tiny.copyWith(color: active ? c.activeNavText : c.textMuted)),
            ),
        ]),
      ),
    );
  }
}

/// Bottom-left card: live workout timer or "next prayer" countdown.
class _SidebarLiveCard extends StatefulWidget {
  const _SidebarLiveCard();
  @override
  State<_SidebarLiveCard> createState() => _SidebarLiveCardState();
}

class _SidebarLiveCardState extends State<_SidebarLiveCard> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final live = app.liveWorkout;
    final todayMin = app.workouts.all.where((w) => sameDay(w.start, DateTime.now())).fold<int>(0, (s, w) => s + w.duration.inMinutes);
    final (slot, at) = app.prayerCalc.next(DateTime.now());
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.sidebar, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(live != null ? t('shell.trackedToday') : t('shell.nextPrayer'), style: NzText.tiny.copyWith(color: c.textMuted))),
          Icon(live != null ? Icons.fiber_manual_record : Icons.mosque_outlined, size: 12, color: live != null ? c.danger : c.textMuted),
        ]),
        const SizedBox(height: 6),
        if (live == null) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(t('prayer.${slot.name}'), style: NzText.h2.copyWith(color: c.text)),
            const SizedBox(width: 6),
            Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(hm(at), style: NzText.small.copyWith(color: c.textMuted))),
          ]),
          const SizedBox(height: 8),
        ] else
          Text('${(todayMin / 60).floor()}h ${two(todayMin % 60)}m', style: NzText.h2.copyWith(color: c.text)),
        const SizedBox(height: 4),
        Pressable(
          onTap: () => Nav.goTo(context, live != null ? Section.training : Section.prayer),
          child: Container(
            height: 34,
            padding: const EdgeInsets.only(left: 4, right: 10),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.rPill)),
                child: Text(
                  live != null ? clock(live.duration) : clock(at.difference(DateTime.now())),
                  style: NzText.mono(12, w: FontWeight.w600).copyWith(color: Colors.black),
                ),
              ),
              const Spacer(),
              Icon(live != null ? Icons.timer_outlined : Icons.arrow_forward_rounded, size: 15, color: c.textMuted),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final lv = app.xp;
    return SizedBox(
      height: 52,
      child: Row(children: [
        // search
        Expanded(
          child: TutorialTarget(id: 'top.search', child: Align(
            alignment: Alignment.centerLeft,
            child: Pressable(
              scale: 0.99,
              onTap: () => showGlobalSearch(context),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                child: Row(children: [
                  Icon(Icons.search_rounded, size: 17, color: c.textMuted),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t('common.search'), maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.textFaint))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(6)),
                    child: Text('Ctrl K', style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 9.5)),
                  ),
                ]),
              ),
            ),
          )),
        ),
        // date
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(longDate(DateTime.now(), I18n.lang), style: NzText.smallStrong.copyWith(color: c.text)),
          ]),
        ),
        const SizedBox(width: 8),
        TutorialTarget(id: 'top.new', child: NzButton(label: t('common.new'), icon: Icons.add_rounded, kind: BtnKind.ghost, small: true, onTap: () => showQuickAdd(context))),
        const SizedBox(width: 8),
        const TutorialTarget(id: 'top.sync', child: SyncDot()),
        const SizedBox(width: 6),
        NzIconButton(
          icon: c.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          tooltip: t('shell.theme'),
          onTap: () => context.appRead.updateSettings((s) => s.theme = c.isDark ? 'light' : 'dark'),
        ),
        const SizedBox(width: 10),
        Pressable(
          onTap: () => Nav.goTo(context, Section.settings),
          child: Row(children: [
            TutorialTarget(id: 'top.avatar', circle: true, child: ProgressRing(
              value: lv.progress,
              size: 36,
              stroke: 2.5,
              center: CircleAvatar(
                radius: 13,
                backgroundColor: c.accent,
                child: Text(app.settings.name.isEmpty ? 'N' : app.settings.name.substring(0, 1).toUpperCase(), style: NzText.smallStrong.copyWith(color: Colors.black)),
              ),
            )),
            const SizedBox(width: 8),
            Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.settings.name, style: NzText.smallStrong.copyWith(color: c.text)),
              Text(t('common.level', {'n': lv.level}), style: NzText.tiny.copyWith(color: c.textFaint)),
            ]),
            const SizedBox(width: 4),
          ]),
        ),
      ]),
    );
  }
}

/// Small sync indicator (green = synced, amber = syncing, grey = local, red = error).
class SyncDot extends StatelessWidget {
  const SyncDot({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    return StreamBuilder<SyncState>(
      stream: app.sync.status,
      initialData: app.sync.state,
      builder: (context, snap) {
        final s = snap.data ?? SyncState.off;
        final (color, label) = switch (s) {
          SyncState.off => (c.textFaint, t('shell.syncOff')),
          SyncState.idle => (c.success, t('shell.synced')),
          SyncState.syncing => (c.accent, t('shell.syncing')),
          SyncState.error => (c.danger, '${t('shell.syncError')}: ${app.sync.lastError ?? ''}'),
        };
        return NzIconButton(
          icon: s == SyncState.off ? Icons.cloud_off_outlined : (s == SyncState.error ? Icons.cloud_off_rounded : Icons.cloud_done_outlined),
          color: color,
          tooltip: label,
          onTap: () => context.appRead.sync.syncNow(),
        );
      },
    );
  }
}

// ─────────────────────────────── Mobile ───────────────────────────────

class _MobileFrame extends StatelessWidget {
  final Section section;
  final ValueChanged<Section> onGo;
  final Widget child;
  const _MobileFrame({required this.section, required this.onGo, required this.child});

  static const _tabs = [Section.overview, Section.tasks, Section.budget];

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final inMenu = !_tabs.contains(section);
    return Scaffold(
      backgroundColor: c.canvas,
      extendBody: true,
      body: SafeArea(bottom: false, child: child),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: c.panel.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: c.border),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? 0.5 : 0.08), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Row(children: [
              _MobTab(icon: Section.overview.icon, label: t('nav.home'), active: section == Section.overview, onTap: () => onGo(Section.overview), tid: 'nav.home'),
              _MobTab(icon: Section.tasks.icon, label: t('nav.tasks'), active: section == Section.tasks, onTap: () => onGo(Section.tasks), tid: 'nav.tasks'),
              Expanded(
                child: Center(
                  child: TutorialTarget(
                    id: 'nav.add',
                    circle: true,
                    child: Pressable(
                    scale: 0.9,
                    onTap: () => showQuickAdd(context),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: c.accentGradient,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: c.accent.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.black, size: 28),
                    ),
                  ),
                  ),
                ),
              ),
              _MobTab(icon: Section.budget.icon, label: t('nav.budget'), active: section == Section.budget, onTap: () => onGo(Section.budget), tid: 'nav.budget'),
              _MobTab(icon: inMenu ? section.icon : Icons.apps_rounded, label: inMenu ? t(section.labelKey) : t('nav.menu'), active: inMenu, onTap: () => _openMenu(context), tid: 'nav.menu'),
            ]),
          ),
        ),
      ),
    );
  }

  void _openMenu(BuildContext context) {
    showNzSheet(context, builder: (ctx) {
      final c = NzColors.of(ctx);
      const items = [Section.rival, Section.projects, Section.work, Section.calendar, Section.habits, Section.goals, Section.training, Section.prayer, Section.sleep, Section.settings];
      return GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        childAspectRatio: 0.9,
        children: [
          for (var i = 0; i < items.length; i++)
            FadeIn(
              index: i,
              child: Pressable(
                onTap: () {
                  Navigator.pop(ctx);
                  onGo(items[i]);
                },
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: items[i] == section ? c.activeNav : c.panelAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.border),
                    ),
                    child: Icon(items[i].icon, color: items[i] == section ? c.activeNavText : c.text, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(t(items[i].labelKey), style: NzText.tiny.copyWith(color: c.text), textAlign: TextAlign.center),
                ]),
              ),
            ),
        ],
      );
    });
  }
}

class _MobTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final String tid;
  const _MobTab({required this.icon, required this.label, required this.active, required this.onTap, required this.tid});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Expanded(
      child: TutorialTarget(
        id: tid,
        child: Pressable(
        scale: 0.9,
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: Nz.med,
            curve: Nz.ease,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(color: active ? c.activeNav : Colors.transparent, borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Icon(icon, size: 20, color: active ? c.activeNavText : c.textMuted),
          ),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(fontSize: 10, color: active ? c.text : c.textMuted)),
        ]),
      ),
      ),
    );
  }
}

