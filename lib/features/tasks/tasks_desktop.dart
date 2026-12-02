import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'board_column.dart';
import 'task_editor.dart';
import 'task_widgets.dart';

class TasksDesktopView extends StatefulWidget {
  const TasksDesktopView({super.key});
  @override
  State<TasksDesktopView> createState() => _TasksDesktopViewState();
}

class _TasksDesktopViewState extends State<TasksDesktopView> {
  int _tab = 0;
  final _filter = TaskFilter();
  final _search = TextEditingController();
  bool _showAllDone = false;
  int _sortCol = 2;
  bool _asc = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final open = app.tasks.all.where((x) => !x.isRecurring && !x.isClosed).toList();
    final projCount = open.map((x) => x.projectId).toSet().length;
    final projects = app.projects.all.where((p) => !p.archived).toList();
    final pname = _filter.projectId.isEmpty ? t('tasks.allProjects') : (app.projects.byId(_filter.projectId)?.name ?? t('tasks.allProjects'));

    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.tasks'),
        subtitle: t('tasks.subtitle', {'n': open.length, 'p': projCount}),
        actions: [TutorialTarget(id: 'tasks.add', child: NzButton(label: t('tasks.new'), icon: Icons.add_rounded, onTap: () => showTaskEditor(context)))],
      ),
      const SizedBox(height: Nz.s4),
      TutorialTarget(id: 'tasks.tabs', child: SlidingTabs(tabs: [t('tasks.tab.board'), t('tasks.tab.all'), t('tasks.tab.myday')], index: _tab, underline: true, onChanged: (i) => setState(() => _tab = i))),
      const SizedBox(height: Nz.s4),
      if (_tab != 2)
        Padding(
          padding: const EdgeInsets.only(bottom: Nz.s4),
          child: Row(children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: NzField(controller: _search, hint: t('tasks.search'), icon: Icons.search_rounded, onChanged: (v) => setState(() => _filter.q = v.trim())),
              ),
            ),
            const SizedBox(width: Nz.s2),
            MenuPill<String>(
              label: pname,
              icon: Icons.folder_open_rounded,
              active: _filter.projectId.isNotEmpty,
              options: [('-', t('tasks.allProjects')), for (final p in projects) (p.id, p.name)],
              onSelected: (v) => setState(() => _filter.projectId = v == '-' ? '' : v),
            ),
            const SizedBox(width: Nz.s2),
            SlidingTabs(
              tabs: [t('common.all'), t('common.work'), t('common.life')],
              index: _filter.area == null ? 0 : (_filter.area == Area.work ? 1 : 2),
              onChanged: (i) => setState(() => _filter.area = i == 0 ? null : (i == 1 ? Area.work : Area.life)),
            ),
            const Spacer(),
          ]),
        ),
      AnimatedSwitcher(
        duration: Nz.med,
        switchInCurve: Nz.ease,
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: switch (_tab) {
            0 => _board(app),
            1 => _table(context, app, c),
            _ => _MyDay(app: app),
          },
        ),
      ),
    ]);
  }

  Widget _board(AppState app) {
    final all = app.tasks.all.where((x) => !x.isRecurring && _filter.match(x, app)).toList()..sort((a, b) => b.order.compareTo(a.order));
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < boardStatuses.length; i++) ...[
        if (i > 0) const SizedBox(width: Nz.s3),
        Expanded(child: _col(all, boardStatuses[i])),
      ],
    ]);
  }

  Widget _col(List<Task> all, TaskStatus s) {
    var list = all.where((x) => x.status == s).toList();
    var hidden = 0;
    if (s == TaskStatus.done) {
      final vis = visibleDone(list, _showAllDone);
      hidden = list.length - vis.length;
      list = vis;
    } else {
      list.sort((a, b) {
        if (a.priority != b.priority) return b.priority - a.priority;
        final ad = a.due?.millisecondsSinceEpoch ?? 1 << 50, bd = b.due?.millisecondsSinceEpoch ?? 1 << 50;
        return ad.compareTo(bd);
      });
    }
    return BoardColumn(
      status: s,
      tasks: list,
      hidden: hidden,
      showAll: _showAllDone,
      projectId: _filter.projectId.isEmpty ? null : _filter.projectId,
      onToggleAll: s == TaskStatus.done ? () => setState(() => _showAllDone = !_showAllDone) : null,
    );
  }

  // ───────────────── table ─────────────────

  Widget _table(BuildContext context, AppState app, NzColors c) {
    final list = app.tasks.all.where((x) => _filter.match(x, app)).toList();
    int cmp(Task a, Task b) {
      switch (_sortCol) {
        case 0:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case 1:
          return projectNameOf(app, a).toLowerCase().compareTo(projectNameOf(app, b).toLowerCase());
        case 2:
          return (a.due?.millisecondsSinceEpoch ?? 1 << 50).compareTo(b.due?.millisecondsSinceEpoch ?? 1 << 50);
        case 3:
          return a.priority.compareTo(b.priority);
        default:
          return a.status.index.compareTo(b.status.index);
      }
    }

    list.sort((a, b) => _asc ? cmp(a, b) : cmp(b, a));
    Widget head(String label, int col, {int flex = 1, double? width}) {
      final active = _sortCol == col;
      final w = Pressable(
        scale: 0.98,
        onTap: () => setState(() {
          if (_sortCol == col) {
            _asc = !_asc;
          } else {
            _sortCol = col;
            _asc = true;
          }
        }),
        child: Row(children: [
          Text(label.toUpperCase(), style: NzText.overline.copyWith(color: active ? c.text : c.textFaint)),
          if (active) Icon(_asc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 12, color: c.accent),
        ]),
      );
      return width != null ? SizedBox(width: width, child: w) : Expanded(flex: flex, child: w);
    }

    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            const SizedBox(width: 38),
            head(t('common.title'), 0, flex: 4),
            head(t('tasks.project'), 1, flex: 2),
            head(t('tasks.due'), 2, flex: 2),
            head(t('tasks.priority'), 3, width: 90),
            head(t('tasks.statusLabel'), 4, width: 110),
          ]),
        ),
        Divider(height: 1, color: c.border),
        if (list.isEmpty) EmptyState(icon: Icons.check_circle_outline_rounded, title: t('tasks.empty')),
        for (var i = 0; i < list.length; i++) _row(context, app, c, list[i], i),
      ]),
    );
  }

  Widget _row(BuildContext context, AppState app, NzColors c, Task x, int i) {
    final p = app.projects.byId(x.projectId);
    final done = x.isDone;
    return Pressable(
      scale: 0.998,
      onTap: () => showTaskEditor(context, task: x),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border.withValues(alpha: 0.6)))),
        child: Row(children: [
          SizedBox(width: 38, child: Align(alignment: Alignment.centerLeft, child: TaskCheck(done: x.isDoneOn(today()), size: 22, onTap: () => app.toggleTask(x)))),
          Expanded(
            flex: 4,
            child: Text(x.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: done ? c.textFaint : c.text, decoration: done ? TextDecoration.lineThrough : null)),
          ),
          Expanded(
            flex: 2,
            child: p == null
                ? Text('—', style: NzText.small.copyWith(color: c.textFaint))
                : Row(children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: paletteColor(p.color), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Flexible(child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.textMuted))),
                  ]),
          ),
          Expanded(flex: 2, child: Text(dueText(x), style: NzText.small.copyWith(color: x.isOverdue ? c.danger : c.textMuted))),
          SizedBox(width: 90, child: Align(alignment: Alignment.centerLeft, child: StatusChip(label: priorityLabel(x.priority), color: priorityColor(c, x.priority)))),
          SizedBox(width: 110, child: Align(alignment: Alignment.centerLeft, child: StatusChip(label: statusLabel(x.status), color: statusColor(c, x.status)))),
        ]),
      ),
    );
  }
}

/// "My day": overdue, today's tasks and recurring ones, with time budget.
class _MyDay extends StatelessWidget {
  final AppState app;
  const _MyDay({required this.app});

  /// Minutes still free today (waking hours till 22:00 minus the remaining work block).
  static int freeMinutes(AppState app) {
    final now = DateTime.now();
    final nowM = now.hour * 60 + now.minute;
    final from = nowM < 7 * 60 ? 7 * 60 : nowM;
    var free = (22 * 60 - from).clamp(0, 24 * 60);
    final s = app.settings;
    if (s.workEnabled && s.workDays.contains(now.weekday)) {
      int p(String v) => (int.tryParse(v.split(':').first) ?? 0) * 60 + (int.tryParse(v.split(':').last) ?? 0);
      final ws = p(s.workStart), we = p(s.workEnd);
      final overlap = (we < 22 * 60 ? we : 22 * 60) - (ws > from ? ws : from);
      if (overlap > 0) free -= overlap;
    }
    return free.clamp(0, 24 * 60);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final day = today();
    final all = tasksForDay(app.tasks.all, day);
    final overdue = all.where((x) => !x.isRecurring && x.isOverdue).toList();
    final todo = all.where((x) => !(x.isRecurring == false && x.isOverdue) && !x.isDoneOn(day) && !x.isFailedOn(day)).toList();
    final done = all.where((x) => x.isDoneOn(day)).toList();
    final est = [...overdue, ...todo].fold<int>(0, (s, x) => s + x.estimateMin);
    final free = freeMinutes(app);
    final ratio = free == 0 ? (est > 0 ? 1.0 : 0.0) : est / free;
    final over = est > free;
    final total = all.length;

    Widget list(List<Task> l) => Column(children: [
          for (var i = 0; i < l.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: FadeIn(index: i, offset: 8, child: TaskLine(task: l[i], day: day))),
        ]);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        flex: 3,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (overdue.isNotEmpty) ...[SectionLabel(t('tasks.overdue'), count: overdue.length, color: c.danger), list(overdue)],
          SectionLabel(t('tasks.today'), count: todo.length),
          if (todo.isEmpty) Panel(child: EmptyState(icon: Icons.wb_sunny_outlined, title: t('tasks.dayClear'))) else list(todo),
          if (done.isNotEmpty) ...[SectionLabel(t('tasks.completed'), count: done.length), list(done)],
        ]),
      ),
      const SizedBox(width: Nz.s4),
      SizedBox(
        width: 300,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Overline(t('tasks.timeBudget')),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(estText(est).isEmpty ? '0${t('common.min')}' : estText(est), style: NzText.number(30).copyWith(color: over ? c.danger : c.text)),
                const SizedBox(width: 6),
                Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(t('tasks.ofFree', {'t': estText(free)}), style: NzText.small.copyWith(color: c.textMuted))),
              ]),
              const SizedBox(height: 12),
              ProgressLine(value: ratio, height: 6, color: over ? c.danger : null),
              const SizedBox(height: 14),
              Row(children: [
                ProgressRing(value: total == 0 ? 0 : done.length / total, size: 46),
                const SizedBox(width: 12),
                Text(t('tasks.doneOf', {'a': done.length, 'b': total}), style: NzText.small.copyWith(color: c.textMuted)),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}
