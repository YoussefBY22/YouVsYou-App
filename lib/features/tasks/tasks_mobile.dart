import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'board_column.dart';
import 'task_editor.dart';
import 'task_widgets.dart';

class TasksMobileView extends StatefulWidget {
  const TasksMobileView({super.key});
  @override
  State<TasksMobileView> createState() => _TasksMobileViewState();
}

class _TasksMobileViewState extends State<TasksMobileView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final day = today();
    final todays = tasksForDay(app.tasks.all, day);
    final done = todays.where((x) => x.isDoneOn(day)).length;
    final open = app.tasks.all.where((x) => !x.isRecurring && !x.isClosed).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: MobileHeader(
          title: t('nav.tasks'),
          subtitle: t('tasks.subtitleMobile', {'n': open}),
          actions: [ProgressRing(value: todays.isEmpty ? 0 : done / todays.length, size: 46, center: Text('$done/${todays.length}', style: NzText.tiny.copyWith(color: NzColors.of(context).text, fontSize: 10)))],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: TutorialTarget(id: 'tasks.tabs', child: SlidingTabs(tabs: [t('tasks.tab.today'), t('tasks.tab.upcoming'), t('tasks.tab.board'), t('tasks.tab.all')], index: _tab, expand: true, onChanged: (i) => setState(() => _tab = i))),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: Nz.med,
          switchInCurve: Nz.ease,
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: switch (_tab) {
              0 => const _TodayTab(),
              1 => const _UpcomingTab(),
              2 => const _BoardTab(),
              _ => const _AllTab(),
            },
          ),
        ),
      ),
    ]);
  }
}

/// Swipe right = done. Swipe left: a short swipe marks "failed", past half deletes (with undo).
class SwipeTask extends StatefulWidget {
  final Task task;
  final DateTime day;
  const SwipeTask({super.key, required this.task, required this.day});
  @override
  State<SwipeTask> createState() => _SwipeTaskState();
}

class _SwipeTaskState extends State<SwipeTask> {
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final task = widget.task;
    final day = widget.day;
    final done = task.isDoneOn(day);
    Widget action(Alignment at, Color col, IconData icon, String label) => Container(
          alignment: at,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(color: col.withValues(alpha: 0.24), borderRadius: BorderRadius.circular(Nz.r3)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: col), const SizedBox(width: 6), Text(label, style: NzText.smallStrong.copyWith(color: col))]),
        );
    return Dismissible(
      key: ValueKey('sw-${task.id}'),
      dismissThresholds: const {DismissDirection.endToStart: 0.15},
      onUpdate: (d) {
        if ((d.progress >= 0.5) != (_progress >= 0.5)) app.platform.haptic();
        setState(() => _progress = d.progress);
      },
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          tickTask(context, task, day: day);
          return false;
        }
        if (_progress >= 0.5) return true;
        app.toggleFailed(task, day: day);
        return false;
      },
      onDismissed: (_) {
        final snapshot = task.toJson();
        app.deleteTask(task.id);
        undoToast(context, t('tasks.deleted'), undo: t('common.undo'), onUndo: () => app.tasks.save(Task.fromJson(snapshot)));
      },
      background: action(Alignment.centerLeft, done ? c.textMuted : c.success, done ? Icons.undo_rounded : Icons.check_rounded, done ? t('common.undo') : statusLabel(TaskStatus.done)),
      secondaryBackground: _progress >= 0.5
          ? action(Alignment.centerRight, c.danger, Icons.delete_outline_rounded, t('common.delete'))
          : action(Alignment.centerRight, c.accentDeep, Icons.close_rounded, statusLabel(TaskStatus.failed)),
      child: TaskLine(task: task, day: day),
    );
  }
}

Widget _stack(List<Task> l, DateTime day) => Column(children: [
      for (var i = 0; i < l.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: FadeIn(index: i, offset: 8, child: SwipeTask(task: l[i], day: day))),
    ]);

class _TodayTab extends StatefulWidget {
  const _TodayTab();
  @override
  State<_TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<_TodayTab> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _add(String v) {
    final s = v.trim();
    if (s.isEmpty) return;
    context.appRead.addTask(s, due: today());
    _ctl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final day = today();
    final all = tasksForDay(app.tasks.all, day);
    final overdue = all.where((x) => !x.isRecurring && x.isOverdue).toList();
    final failed = all.where((x) => x.isFailedOn(day)).toList();
    final open = all.where((x) => !x.isDoneOn(day) && !x.isFailedOn(day) && !(!x.isRecurring && x.isOverdue)).toList();
    final scheduled = open.where((x) => x.hasTime && x.due != null).toList()
      ..sort((a, b) {
        final am = a.due!.hour * 60 + a.due!.minute, bm = b.due!.hour * 60 + b.due!.minute;
        return am.compareTo(bm);
      });
    final anytime = open.where((x) => !(x.hasTime && x.due != null)).toList();
    final done = all.where((x) => x.isDoneOn(day)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        TutorialTarget(id: 'tasks.add', child: NzField(controller: _ctl, hint: t('tasks.quickAddToday'), icon: Icons.add_rounded, onSubmit: _add)),
        if (all.isEmpty) Padding(padding: const EdgeInsets.only(top: 24), child: EmptyState(icon: Icons.wb_sunny_outlined, title: t('tasks.dayClear'), body: t('tasks.dayClearBody'))),
        if (overdue.isNotEmpty) ...[SectionLabel(t('tasks.overdue'), count: overdue.length, color: c.danger), _stack(overdue, day)],
        if (scheduled.isNotEmpty) ...[SectionLabel(t('tasks.scheduled'), count: scheduled.length), _stack(scheduled, day)],
        if (anytime.isNotEmpty) ...[SectionLabel(t('tasks.anytime'), count: anytime.length), _stack(anytime, day)],
        if (done.isNotEmpty) ...[SectionLabel(t('tasks.completed'), count: done.length), _stack(done, day)],
        if (failed.isNotEmpty) ...[SectionLabel(t('tasks.status.failed'), count: failed.length, color: c.danger), _stack(failed, day)],
      ],
    );
  }
}

class _UpcomingTab extends StatelessWidget {
  const _UpcomingTab();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final children = <Widget>[];
    for (var i = 1; i <= 14; i++) {
      final d = today().add(Duration(days: i));
      final l = app.tasks.all.where((x) => !x.isRecurring && x.due != null && sameDay(x.due!, d) && !x.isClosed).toList()
        ..sort((a, b) => a.due!.compareTo(b.due!));
      if (l.isEmpty) continue;
      children.add(SectionLabel(i == 1 ? t('common.tomorrow') : longDate(d, I18n.lang), count: l.length));
      children.add(_stack(l, d));
    }
    if (children.isEmpty) {
      children.add(Padding(padding: const EdgeInsets.only(top: 40), child: EmptyState(icon: Icons.event_available_rounded, title: t('tasks.nothingUpcoming'))));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), children: [
      Text(t('tasks.next14'), style: NzText.small.copyWith(color: c.textMuted)),
      ...children,
    ]);
  }
}

/// Phone board: statuses stacked vertically; tap a header to open or close it.
class _BoardTab extends StatefulWidget {
  const _BoardTab();
  @override
  State<_BoardTab> createState() => _BoardTabState();
}

class _BoardTabState extends State<_BoardTab> {
  final Set<TaskStatus> _open = {TaskStatus.todo, TaskStatus.doing};
  final Set<String> _leaving = {};
  bool _showAll = false;

  Future<void> _move(Task task, TaskStatus to) async {
    final app = context.appRead;
    if (to == TaskStatus.done && app.blockersOf(task).isNotEmpty) {
      toast(context, t('tasks.blockedBy', {'t': app.blockersOf(task).first.title}));
      return;
    }
    setState(() => _leaving.add(task.id));
    app.platform.haptic();
    await Future<void>.delayed(const Duration(milliseconds: 260));
    app.setTaskStatus(task, to);
    if (mounted) {
      setState(() {
        _leaving.remove(task.id);
        _open.add(to);
      });
    }
  }

  Widget _row(Task task) {
    final c = NzColors.of(context);
    final gone = _leaving.contains(task.id);
    final next = switch (task.status) {
      TaskStatus.todo => TaskStatus.doing,
      TaskStatus.doing => TaskStatus.review,
      _ => TaskStatus.done,
    };
    Widget button(IconData icon, Color col, TaskStatus to) => Pressable(
          scale: 0.85,
          onTap: () => _move(task, to),
          child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 20, color: col)),
        );
    return AnimatedSlide(
      key: ValueKey('${task.id}-${task.status.name}'),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInCubic,
      offset: Offset(0, gone ? 0.9 : 0),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: gone ? 0 : 1,
        child: FadeIn(
          offset: -10,
          child: Pressable(
            scale: 0.985,
            onTap: () => showTaskEditor(context, task: task),
            onLongPress: () => showSubtasks(context, task),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
              decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
              child: Row(children: [
                Container(width: 3, height: 30, decoration: BoxDecoration(color: priorityColor(c, task.priority), borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: task.isClosed ? c.textMuted : c.text)),
                    Text(task.isClosed && task.doneAt != null ? shortDate(task.doneAt!, I18n.lang) : dueText(task), style: NzText.tiny.copyWith(color: task.isOverdue ? c.danger : c.textFaint)),
                  ]),
                ),
                ChainBadge(task),
                if (task.isClosed)
                  button(Icons.undo_rounded, c.textMuted, TaskStatus.todo)
                else ...[
                  if (next != TaskStatus.done) button(Icons.arrow_downward_rounded, c.textMuted, next),
                  button(Icons.close_rounded, c.danger, TaskStatus.failed),
                  button(Icons.check_rounded, c.success, TaskStatus.done),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final all = app.tasks.all.where((x) => !x.isRecurring).toList()..sort((a, b) => b.order.compareTo(a.order));
    Widget column(TaskStatus s) {
      var l = all.where((x) => x.status == s).toList();
      final total = l.length;
      if (s == TaskStatus.done) l = visibleDone(l, _showAll);
      final open = _open.contains(s);
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
        decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Pressable(
            scale: 0.99,
            onTap: () => setState(() => open ? _open.remove(s) : _open.add(s)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor(c, s), shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(columnTitle(s), style: NzText.bodyStrong.copyWith(color: c.text)),
                const Spacer(),
                Text('$total', style: NzText.smallStrong.copyWith(color: c.textMuted)),
                const SizedBox(width: 6),
                AnimatedRotation(turns: open ? 0.5 : 0, duration: Nz.fast, child: Icon(Icons.expand_more_rounded, size: 18, color: c.textMuted)),
              ]),
            ),
          ),
          AnimatedSize(
            duration: Nz.med,
            curve: Nz.ease,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final x in l) _row(x),
                    if (l.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t('tasks.colEmpty'), textAlign: TextAlign.center, style: NzText.small.copyWith(color: c.textFaint))),
                    if (s == TaskStatus.done && (total > l.length || _showAll))
                      Pressable(
                        onTap: () => setState(() => _showAll = !_showAll),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(child: Text(_showAll ? t('tasks.showRecent') : t('tasks.showAll', {'n': total - l.length}), style: NzText.small.copyWith(color: c.accent))),
                        ),
                      ),
                  ]),
          ),
        ]),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [for (final s in boardStatuses) column(s)],
    );
  }
}

/// Every task; the "done" and "failed" views are grouped by the day they were closed.
class _AllTab extends StatefulWidget {
  const _AllTab();
  @override
  State<_AllTab> createState() => _AllTabState();
}

class _AllTabState extends State<_AllTab> {
  final _filter = TaskFilter();
  String _scope = 'open';

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final history = _scope == 'done' || _scope == 'failed';
    final l = app.tasks.all.where((x) {
      if (!_filter.match(x, app)) return false;
      return switch (_scope) { 'open' => !x.isClosed, 'done' => x.isDone, 'failed' => x.isFailed, _ => true };
    }).toList();
    DateTime closed(Task x) => dateOnly(x.doneAt ?? x.createdAt);
    if (history) {
      l.sort((a, b) => (b.doneAt ?? b.createdAt).compareTo(a.doneAt ?? a.createdAt));
    } else {
      l.sort((a, b) => (a.due?.millisecondsSinceEpoch ?? 1 << 50).compareTo(b.due?.millisecondsSinceEpoch ?? 1 << 50));
    }
    final rows = <Widget>[];
    DateTime? group;
    for (var i = 0; i < l.length; i++) {
      if (history && (group == null || !sameDay(group, closed(l[i])))) {
        group = closed(l[i]);
        rows.add(SectionLabel(longDate(group, I18n.lang), count: l.where((x) => sameDay(closed(x), group!)).length));
      }
      rows.add(Padding(padding: const EdgeInsets.only(bottom: 8), child: FadeIn(index: i.clamp(0, 8), offset: 6, child: SwipeTask(task: l[i], day: today()))));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), children: [
      NzField(hint: t('tasks.search'), icon: Icons.search_rounded, onChanged: (v) => setState(() => _filter.q = v.trim())),
      const SizedBox(height: 8),
      ChoiceRow<String>(
        values: const ['open', 'done', 'failed', 'all'],
        selected: _scope,
        wrap: false,
        label: (s) => t('tasks.scope.$s'),
        onSelect: (s) => setState(() => _scope = s),
      ),
      const SizedBox(height: 10),
      if (l.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: EmptyState(icon: Icons.check_circle_outline_rounded, title: t('tasks.empty'))),
      ...rows,
    ]);
  }
}
