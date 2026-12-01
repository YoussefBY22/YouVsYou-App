import '../../ui/kit/kit.dart';
import 'board_column.dart';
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
    final open = app.tasks.all.where((x) => !x.isRecurring && !x.isDone).length;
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
        child: SlidingTabs(tabs: [t('tasks.tab.today'), t('tasks.tab.upcoming'), t('tasks.tab.board'), t('tasks.tab.all')], index: _tab, expand: true, onChanged: (i) => setState(() => _tab = i)),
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

/// Swipe right = complete, swipe left = delete with undo.
class SwipeTask extends StatelessWidget {
  final Task task;
  final DateTime day;
  const SwipeTask({super.key, required this.task, required this.day});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final done = task.isDoneOn(day);
    return Dismissible(
      key: ValueKey('sw-${task.id}'),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          app.toggleTask(task, day: day);
          return false;
        }
        return true;
      },
      onDismissed: (_) {
        final snapshot = task.toJson();
        app.deleteTask(task.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(t('tasks.deleted')),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(label: t('common.undo'), onPressed: () => app.tasks.save(Task.fromJson(snapshot))),
          ));
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(color: (done ? c.textMuted : c.success).withValues(alpha: 0.25), borderRadius: BorderRadius.circular(Nz.r3)),
        child: Icon(done ? Icons.undo_rounded : Icons.check_rounded, color: done ? c.textMuted : c.success),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: c.danger.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(Nz.r3)),
        child: Icon(Icons.delete_outline_rounded, color: c.danger),
      ),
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
    final open = all.where((x) => !x.isDoneOn(day) && !(!x.isRecurring && x.isOverdue)).toList();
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
        NzField(controller: _ctl, hint: t('tasks.quickAddToday'), icon: Icons.add_rounded, onSubmit: _add),
        if (all.isEmpty) Padding(padding: const EdgeInsets.only(top: 24), child: EmptyState(icon: Icons.wb_sunny_outlined, title: t('tasks.dayClear'), body: t('tasks.dayClearBody'))),
        if (overdue.isNotEmpty) ...[SectionLabel(t('tasks.overdue'), count: overdue.length, color: c.danger), _stack(overdue, day)],
        if (scheduled.isNotEmpty) ...[SectionLabel(t('tasks.scheduled'), count: scheduled.length), _stack(scheduled, day)],
        if (anytime.isNotEmpty) ...[SectionLabel(t('tasks.anytime'), count: anytime.length), _stack(anytime, day)],
        if (done.isNotEmpty) ...[SectionLabel(t('tasks.completed'), count: done.length), _stack(done, day)],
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
      final l = app.tasks.all.where((x) => !x.isRecurring && x.due != null && sameDay(x.due!, d) && !x.isDone).toList()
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

class _BoardTab extends StatefulWidget {
  const _BoardTab();
  @override
  State<_BoardTab> createState() => _BoardTabState();
}

class _BoardTabState extends State<_BoardTab> {
  final _pc = PageController(viewportFraction: 0.92);
  int _page = 0;
  bool _showAll = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final all = app.tasks.all.where((x) => !x.isRecurring).toList()..sort((a, b) => b.order.compareTo(a.order));
    return Column(children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < boardStatuses.length; i++)
            AnimatedContainer(
              duration: Nz.med,
              curve: Nz.ease,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _page ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(color: i == _page ? statusColor(c, boardStatuses[i]) : c.pillIdle, borderRadius: BorderRadius.circular(4)),
            ),
        ]),
      ),
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: boardStatuses.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final s = boardStatuses[i];
            var l = all.where((x) => x.status == s).toList();
            var hidden = 0;
            if (s == TaskStatus.done) {
              final v = visibleDone(l, _showAll);
              hidden = l.length - v.length;
              l = v;
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 120),
                child: BoardColumn(
                  status: s,
                  tasks: l,
                  hidden: hidden,
                  showAll: _showAll,
                  drag: false,
                  onToggleAll: s == TaskStatus.done ? () => setState(() => _showAll = !_showAll) : null,
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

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
    final l = app.tasks.all.where((x) {
      if (!_filter.match(x, app)) return false;
      if (_scope == 'open') return !x.isDone;
      if (_scope == 'done') return x.isDone;
      return true;
    }).toList()
      ..sort((a, b) => (a.due?.millisecondsSinceEpoch ?? 1 << 50).compareTo(b.due?.millisecondsSinceEpoch ?? 1 << 50));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), children: [
      NzField(hint: t('tasks.search'), icon: Icons.search_rounded, onChanged: (v) => setState(() => _filter.q = v.trim())),
      const SizedBox(height: 8),
      ChoiceRow<String>(
        values: const ['open', 'done', 'all'],
        selected: _scope,
        wrap: false,
        label: (s) => t('tasks.scope.$s'),
        onSelect: (s) => setState(() => _scope = s),
      ),
      const SizedBox(height: 10),
      if (l.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: EmptyState(icon: Icons.check_circle_outline_rounded, title: t('tasks.empty'))),
      for (var i = 0; i < l.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: FadeIn(index: i.clamp(0, 8), offset: 6, child: SwipeTask(task: l[i], day: today()))),
    ]);
  }
}
