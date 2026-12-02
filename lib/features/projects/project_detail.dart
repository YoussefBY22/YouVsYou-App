import '../../ui/kit/kit.dart';
import '../tasks/task_editor.dart';
import '../tasks/task_widgets.dart';
import 'project_editor.dart';
import 'project_widgets.dart';
import 'voice_capture.dart';

class ProjectDetailPage extends StatefulWidget {
  final String projectId;
  const ProjectDetailPage({super.key, required this.projectId});
  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  final _taskCtl = TextEditingController();
  final _msCtl = TextEditingController();
  DateTime? _msDate;

  @override
  void dispose() {
    _taskCtl.dispose();
    _msCtl.dispose();
    super.dispose();
  }

  void _addTask(Project p, String v) {
    final s = v.trim();
    if (s.isEmpty) return;
    context.appRead.addTask(s, projectId: p.id, area: p.area);
    _taskCtl.clear();
  }

  void _addMilestone(Project p) {
    final s = _msCtl.text.trim();
    if (s.isEmpty) return;
    p.milestones.add(Milestone(id: newId(), title: s, date: _msDate));
    context.appRead.projects.save(p);
    _msCtl.clear();
    setState(() => _msDate = null);
  }

  Future<void> _delete(Project p) async {
    final app = context.appRead;
    final n = projectTasks(app, p).length;
    final ok = await confirm(context, t('projects.deleteTitle'), body: t('projects.deleteBody', {'n': n}), ok: t('common.delete'), danger: true);
    if (!ok || !mounted) return;
    for (final x in projectTasks(app, p)) {
      app.deleteTask(x.id);
    }
    app.projects.remove(p.id);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final p = app.projects.byId(widget.projectId);
    if (p == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return Material(color: c.canvas, child: const SizedBox());
    }
    final wide = isDesktopLayout(context);
    final left = [_tasksPanel(c, app, p), _ganttPanel(c, app, p)];
    final right = [_milestonesPanel(c, app, p), _descPanel(c, p), _actions(c, app, p)];
    return Material(
      color: c.canvas,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 120),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _header(c, app, p),
                const SizedBox(height: Nz.s4),
                _hero(c, app, p, wide),
                const SizedBox(height: Nz.s3),
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 3, child: _gap(left)),
                    const SizedBox(width: Nz.s3),
                    Expanded(flex: 2, child: _gap(right)),
                  ])
                else
                  _gap([right[0], left[0], left[1], right[1], right[2]]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gap(List<Widget> l) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < l.length; i++) ...[if (i > 0) const SizedBox(height: Nz.s3), FadeIn(index: i, child: l[i])],
      ]);

  Widget _header(NzColors c, AppState app, Project p) {
    final col = paletteColor(p.color);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      NzIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Overline(kindLabel(p.kind)),
            const SizedBox(width: 10),
            StatusChip(label: pStatusLabel(p.status), color: pStatusColor(c, p.status)),
            if (p.archived) ...[const SizedBox(width: 6), StatusChip(label: t('projects.archived'), color: c.textFaint)],
          ]),
          const SizedBox(height: 6),
          Text(p.name, style: NzText.h1.copyWith(color: c.text)),
          if (p.subtitle.isNotEmpty) Text(p.subtitle, style: NzText.small.copyWith(color: c.textMuted)),
        ]),
      ),
      const SizedBox(width: 8),
      NzIconButton(
        icon: p.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
        color: p.pinned ? c.pillDoneText : null,
        background: p.pinned ? c.pillDone : null,
        onTap: () {
          p.pinned = !p.pinned;
          app.projects.save(p);
        },
      ),
      const SizedBox(width: 6),
      NzIconButton(icon: Icons.edit_outlined, onTap: () => showProjectEditor(context, project: p)),
    ]);
  }

  Widget _stat(NzColors c, String label, Widget value, {IconData? icon}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [if (icon != null) ...[Icon(icon, size: 12, color: c.textFaint), const SizedBox(width: 5)], Flexible(child: Overline(label))]),
          const SizedBox(height: 10),
          value,
        ]),
      );

  Widget _hero(NzColors c, AppState app, Project p, bool wide) {
    final prog = projectProgress(p, app.tasks.all);
    final (done, total) = taskCounts(app, p);
    final open = projectTasks(app, p, recurring: false).where((x) => !x.isClosed).toList();
    final minLeft = open.fold<int>(0, (s, x) => s + x.estimateMin);
    final daysLeft = p.end == null ? null : dateOnly(p.end!).difference(today()).inDays;
    final late = isLate(p, prog);
    final ms = p.milestones;
    final tiles = [
      _stat(c, t('projects.tasksLabel'), Text('$done/$total', style: NzText.number(24).copyWith(color: c.text)), icon: Icons.check_circle_outline_rounded),
      _stat(
          c,
          t('projects.daysLeft'),
          Text(
            p.status == ProjectStatus.done || prog >= 1 ? t('projects.deliveredMeta') : (daysLeft == null ? '—' : (daysLeft < 0 ? '${-daysLeft}' : '$daysLeft')),
            style: NzText.number(24).copyWith(color: late ? c.danger : c.text),
          ),
          icon: Icons.schedule_rounded),
      _stat(c, t('projects.hoursLeft'), Text(minLeft == 0 ? '0h' : estText(minLeft), style: NzText.number(24).copyWith(color: c.text)), icon: Icons.hourglass_empty_rounded),
      _stat(c, t('projects.milestonesLabel'), Text('${ms.where((m) => m.done).length}/${ms.length}', style: NzText.number(24).copyWith(color: c.text)), icon: Icons.flag_outlined),
    ];
    final ring = ProgressRing(value: prog, size: wide ? 132 : 112, stroke: 9, color: prog >= 1 ? null : paletteColor(p.color), center: AnimatedNumber(value: prog * 100, format: (v) => '${v.round()}%', style: NzText.number(wide ? 26 : 22).copyWith(color: c.text)));
    final grid = LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth > 520 ? 4 : 2;
      final w = (box.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [for (final tl in tiles) SizedBox(width: w, child: tl)]);
    });
    return Panel(
      child: Column(children: [
        wide
            ? Row(children: [ring, const SizedBox(width: Nz.s6), Expanded(child: grid)])
            : Column(children: [ring, const SizedBox(height: Nz.s4), grid]),
        if (p.manualProgress != null) ...[
          const SizedBox(height: Nz.s3),
          Row(children: [
            Text(t('projects.manualProgress'), style: NzText.small.copyWith(color: c.textMuted)),
            Expanded(
              child: Slider(
                value: p.manualProgress!.clamp(0, 1).toDouble(),
                onChanged: (v) {
                  p.manualProgress = (v * 20).round() / 20;
                  app.projects.save(p);
                },
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  // ───────────────── tasks ─────────────────

  Widget _tasksPanel(NzColors c, AppState app, Project p) {
    final all = projectTasks(app, p);
    return Panel(
      title: t('nav.tasks'),
      subtitle: t('projects.tasksSub', {'n': all.where((x) => !x.isClosed).length}),
      trailing: NzIconButton(icon: Icons.add_rounded, size: 34, onTap: () => showTaskEditor(context, projectId: p.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        NzField(controller: _taskCtl, hint: t('projects.addTaskHint'), icon: Icons.add_rounded, onSubmit: (v) => _addTask(p, v)),
        if (all.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: EmptyState(
              icon: Icons.checklist_rounded,
              title: t('projects.noTasks'),
              action: NzButton(label: t('projects.planVoice'), icon: Icons.mic_none_rounded, kind: BtnKind.solid, small: true, onTap: () => showVoiceCapture(context, projectId: p.id)),
            ),
          ),
        for (final s in TaskStatus.values) ...[
          Builder(builder: (_) {
            final l = all.where((x) => x.isRecurring ? (s == TaskStatus.todo && !x.isDoneOn(today())) || (s == TaskStatus.done && x.isDoneOn(today())) : x.status == s).toList();
            if (l.isEmpty) return const SizedBox.shrink();
            l.sort((a, b) => b.priority != a.priority ? b.priority - a.priority : (a.due?.millisecondsSinceEpoch ?? 1 << 50).compareTo(b.due?.millisecondsSinceEpoch ?? 1 << 50));
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionLabel(statusLabel(s), count: l.length, color: statusColor(c, s)),
              for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 6), child: TaskLine(task: x, day: today(), showProject: false)),
            ]);
          }),
        ],
      ]),
    );
  }

  // ───────────────── gantt ─────────────────

  Widget _ganttPanel(NzColors c, AppState app, Project p) {
    final dated = projectTasks(app, p, recurring: false).where((x) => x.due != null).toList()..sort((a, b) => a.due!.compareTo(b.due!));
    if (dated.isEmpty) return const SizedBox.shrink();
    final narrow = !isDesktopLayout(context);
    final rows = [
      for (final x in dated.take(14))
        () {
          final end = dateOnly(x.due!);
          var start = dateOnly(x.createdAt);
          if (start.isAfter(end)) start = end;
          return GanttRow(
            title: x.title,
            start: start,
            end: end,
            progress: x.isDone ? 1 : (x.status == TaskStatus.review ? 0.8 : (x.status == TaskStatus.doing ? 0.45 : 0)),
            color: paletteColor(p.color),
            onTap: () => showTaskEditor(context, task: x),
          );
        }(),
    ];
    return Panel(
      title: t('projects.taskTimeline'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [LegendDot(t('projects.legendDone'), c.accent), const SizedBox(width: 10), LegendDot(t('projects.legendToGo'), c.pillIdle)]),
      child: GanttTimeline(rows: rows, labelWidth: narrow ? 110 : 160, rowHeight: 36),
    );
  }

  // ───────────────── milestones ─────────────────

  Widget _milestonesPanel(NzColors c, AppState app, Project p) {
    final ms = [...p.milestones]..sort((a, b) => (a.date?.millisecondsSinceEpoch ?? 1 << 50).compareTo(b.date?.millisecondsSinceEpoch ?? 1 << 50));
    return Panel(
      title: t('projects.milestones'),
      subtitle: ms.isEmpty ? null : t('projects.msDone', {'a': ms.where((m) => m.done).length, 'b': ms.length}),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final m in ms)
          Pressable(
            scale: 0.99,
            onTap: () => _editMilestone(p, m),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                TaskCheck(
                  done: m.done,
                  size: 24,
                  onTap: () {
                    m.done = !m.done;
                    app.projects.save(p);
                    app.platform.haptic();
                  },
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(m.title, style: NzText.bodyStrong.copyWith(color: m.done ? c.textFaint : c.text, decoration: m.done ? TextDecoration.lineThrough : null))),
                if (m.date != null)
                  Text(shortDate(m.date!, I18n.lang), style: NzText.tiny.copyWith(color: !m.done && dateOnly(m.date!).isBefore(today()) ? c.danger : c.textMuted)),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: NzField(controller: _msCtl, hint: t('projects.addMilestone'), onSubmit: (_) => _addMilestone(p))),
          const SizedBox(width: 6),
          NzIconButton(
            icon: Icons.event_rounded,
            size: 42,
            color: _msDate != null ? c.accent : null,
            onTap: () async {
              final d = await pickDate(context, initial: _msDate ?? today());
              if (d != null) setState(() => _msDate = dateOnly(d));
            },
          ),
          const SizedBox(width: 6),
          NzIconButton(icon: Icons.check_rounded, size: 42, onTap: () => _addMilestone(p)),
        ]),
        if (_msDate != null) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(shortDate(_msDate!, I18n.lang), style: NzText.tiny.copyWith(color: c.accent))),
      ]),
    );
  }

  Future<void> _editMilestone(Project p, Milestone m) async {
    final title = TextEditingController(text: m.title);
    DateTime? date = m.date;
    await showNzSheet<void>(
      context,
      title: t('projects.editMilestone'),
      maxWidth: 440,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          NzField(controller: title, autofocus: true),
          const SizedBox(height: 10),
          Row(children: [
            NzButton(
              label: date == null ? t('tasks.pickDate') : shortDate(date!, I18n.lang),
              icon: Icons.event_rounded,
              kind: BtnKind.ghost,
              small: true,
              onTap: () async {
                final d = await pickDate(ctx, initial: date ?? today());
                if (d != null) set(() => date = dateOnly(d));
              },
            ),
            if (date != null) ...[const SizedBox(width: 6), NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => set(() => date = null))],
          ]),
          const SizedBox(height: 16),
          Row(children: [
            NzButton(
              label: t('common.delete'),
              kind: BtnKind.danger,
              icon: Icons.delete_outline_rounded,
              onTap: () {
                p.milestones.removeWhere((x) => x.id == m.id);
                context.appRead.projects.save(p);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: NzButton(
                label: t('common.save'),
                expand: true,
                onTap: () {
                  if (title.text.trim().isNotEmpty) m.title = title.text.trim();
                  m.date = date;
                  context.appRead.projects.save(p);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ]),
        ]);
      }),
    );
    Future.delayed(const Duration(milliseconds: 500), title.dispose);
  }

  // ───────────────── description + actions ─────────────────

  Widget _descPanel(NzColors c, Project p) {
    return Panel(
      title: t('projects.description'),
      trailing: NzIconButton(icon: Icons.edit_outlined, size: 32, onTap: () => showProjectEditor(context, project: p)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.description.isEmpty ? t('projects.noDescription') : p.description, style: NzText.body.copyWith(color: p.description.isEmpty ? c.textFaint : c.textMuted)),
        if (p.start != null || p.end != null) ...[
          const SizedBox(height: 12),
          MetaItem(icon: Icons.date_range_rounded, text: '${p.start == null ? '…' : shortDate(p.start!, I18n.lang)}  →  ${p.end == null ? '…' : shortDate(p.end!, I18n.lang)}'),
        ],
        if (p.budget > 0) ...[const SizedBox(height: 6), MetaItem(icon: Icons.payments_outlined, text: money(p.budget, currency: context.app.settings.currency))],
      ]),
    );
  }

  Widget _actions(NzColors c, AppState app, Project p) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      NzButton(label: t('projects.planVoice'), icon: Icons.mic_none_rounded, kind: BtnKind.solid, onTap: () => showVoiceCapture(context, projectId: p.id)),
      NzButton(
        label: p.archived ? t('projects.unarchive') : t('projects.archive'),
        icon: p.archived ? Icons.unarchive_outlined : Icons.archive_outlined,
        kind: BtnKind.ghost,
        onTap: () {
          p.archived = !p.archived;
          app.projects.save(p);
          if (p.archived) Navigator.of(context).maybePop();
        },
      ),
      NzButton(label: t('common.delete'), icon: Icons.delete_outline_rounded, kind: BtnKind.danger, onTap: () => _delete(p)),
    ]);
  }
}
