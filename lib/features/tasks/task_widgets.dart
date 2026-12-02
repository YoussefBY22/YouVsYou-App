import '../../ui/kit/kit.dart';
import 'task_editor.dart';

/// Filter shared by the board / table / lists.
class TaskFilter {
  String q = '';
  String projectId = ''; // '' = all projects
  Area? area;
  TaskFilter();

  bool get active => q.isNotEmpty || projectId.isNotEmpty || area != null;

  bool match(Task t, AppState app) {
    if (projectId.isNotEmpty && t.projectId != projectId) return false;
    if (area != null && t.area != area) return false;
    if (q.isNotEmpty) {
      final s = q.toLowerCase();
      final p = app.projects.byId(t.projectId)?.name ?? '';
      if (!t.title.toLowerCase().contains(s) && !p.toLowerCase().contains(s) && !t.notes.toLowerCase().contains(s)) return false;
    }
    return true;
  }
}

String statusLabel(TaskStatus s) => t('tasks.status.${s.name}');

Color statusColor(NzColors c, TaskStatus s) => switch (s) {
      TaskStatus.todo => c.textMuted,
      TaskStatus.doing => c.accent,
      TaskStatus.review => c.info,
      TaskStatus.done => c.success,
      TaskStatus.failed => c.danger,
    };

String priorityLabel(int p) => t('tasks.prio.${p.clamp(0, 2)}');

Color priorityColor(NzColors c, int p) => p >= 2 ? c.danger : (p == 1 ? c.success : const Color(0xFFF5D547));

/// Ticks a task, or explains why it cannot be ticked yet.
void tickTask(BuildContext context, Task task, {DateTime? day}) {
  final app = context.appRead;
  if (!app.toggleTask(task, day: day)) {
    toast(context, t('tasks.blockedBy', {'t': app.blockersOf(task).first.title}));
  }
}

/// Step number of a task inside its dependency chain (1 = first).
int chainStep(AppState app, Task task, [Set<String> seen = const {}]) {
  if (seen.contains(task.id)) return 0;
  var best = 0;
  for (final id in task.dependsOn) {
    final d = app.tasks.byId(id);
    if (d == null) continue;
    final s = chainStep(app, d, {...seen, task.id});
    if (s > best) best = s;
  }
  return best + 1;
}

/// Numbered badge shared by all tasks of one chain (same colour), with a lock while waiting.
class ChainBadge extends StatelessWidget {
  final Task task;
  const ChainBadge(this.task, {super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final linked = task.dependsOn.isNotEmpty || app.tasks.all.any((x) => x.dependsOn.contains(task.id));
    if (!linked) return const SizedBox.shrink();
    var root = task;
    final seen = <String>{};
    while (root.dependsOn.isNotEmpty && seen.add(root.id)) {
      final d = app.tasks.byId(root.dependsOn.first);
      if (d == null) break;
      root = d;
    }
    final color = paletteColor(root.id.codeUnits.fold<int>(0, (a, b) => a + b));
    final blocked = !task.isDone && app.blockersOf(task).isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: color)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(blocked ? Icons.lock_rounded : Icons.link_rounded, size: 11, color: color),
        const SizedBox(width: 3),
        Text('${chainStep(app, task)}', style: NzText.tiny.copyWith(color: color, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Subtasks of a task (long press).
Future<void> showSubtasks(BuildContext context, Task task) {
  final input = TextEditingController();
  return showNzSheet<void>(
    context,
    title: task.title,
    builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
      final c = NzColors.of(ctx);
      final app = context.appRead;
      void save() {
        app.tasks.save(task);
        refresh(() {});
      }

      void add(String v) {
        if (v.trim().isEmpty) return;
        task.checklist = [...task.checklist, '0|${v.trim()}'];
        input.clear();
        save();
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('tasks.subtasks', {'a': task.checklistDone, 'b': task.checklist.length}), style: NzText.small.copyWith(color: c.textMuted)),
        const SizedBox(height: 8),
        for (var i = 0; i < task.checklist.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              TaskCheck(
                done: task.checklist[i].startsWith('1|'),
                size: 24,
                onTap: () {
                  final s = task.checklist[i];
                  task.checklist[i] = '${s.startsWith('1|') ? 0 : 1}${s.substring(1)}';
                  save();
                },
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(task.checklist[i].substring(task.checklist[i].indexOf('|') + 1), style: NzText.body.copyWith(color: c.text))),
            ]),
          ),
        const SizedBox(height: 6),
        NzField(controller: input, hint: t('tasks.addItem'), icon: Icons.add_rounded, onSubmit: add),
        const SizedBox(height: 10),
        NzButton(
          label: t('tasks.edit'),
          kind: BtnKind.ghost,
          expand: true,
          onTap: () {
            Navigator.pop(ctx);
            showTaskEditor(context, task: task);
          },
        ),
      ]);
    }),
  );
}

String recurrenceLabel(Recurrence r) => t('tasks.rec.${r.name}');

/// "in 2 days", "yesterday 14:30", "Daily".
String dueText(Task task) {
  if (task.isRecurring) return recurrenceLabel(task.recurrence);
  final d = task.due;
  if (d == null) return t('tasks.noDate');
  final r = relativeDay(d, I18n.lang);
  return task.hasTime ? '$r ${hm(d)}' : r;
}

String estText(int min) {
  if (min <= 0) return '';
  if (min < 60) return '$min${t('common.min')}';
  final h = min ~/ 60, m = min % 60;
  return m == 0 ? '$h${t('common.h')}' : '$h${t('common.h')}${two(m)}';
}

String projectNameOf(AppState app, Task task) => app.projects.byId(task.projectId)?.name ?? '';

String initialOf(String s) => s.trim().isEmpty ? 'N' : s.trim().characters.first.toUpperCase();

double checklistRatio(Task t) => t.checklist.isEmpty ? (t.isDone ? 1 : 0) : t.checklistDone / t.checklist.length;

/// Big round checkbox with a springy tick.
class TaskCheck extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  const TaskCheck({super.key, required this.done, required this.onTap, this.size = 26, this.color});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = color ?? c.success;
    return Pressable(
      scale: 0.82,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.med,
        curve: Nz.ease,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? col : Colors.transparent,
          border: Border.all(color: done ? col : c.textFaint, width: 1.7),
        ),
        child: AnimatedScale(
          scale: done ? 1 : 0,
          duration: const Duration(milliseconds: 420),
          curve: Curves.elasticOut,
          child: Icon(Icons.check_rounded, size: size * 0.66, color: Colors.black),
        ),
      ),
    );
  }
}

/// Board card (reference: project, title, checklist progress, avatar, due, priority).
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  const TaskCard({super.key, required this.task, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final proj = projectNameOf(app, task);
    final accent = priorityColor(c, task.priority);
    final overdue = task.isOverdue;
    return Pressable(
      scale: 0.985,
      onTap: onTap ?? () => showTaskEditor(context, task: task),
      onLongPress: onTap == null ? () => showSubtasks(context, task) : null,
      child: Container(
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AnimatedContainer(duration: Nz.med, width: 3, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (proj.isNotEmpty) Text(proj, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textFaint)),
                  const SizedBox(height: 2),
                  Text(task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NzText.bodyStrong.copyWith(color: task.isDone ? c.textMuted : c.text, decoration: task.isDone ? TextDecoration.lineThrough : null)),
                  if (task.checklist.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: ProgressLine(value: checklistRatio(task), height: 3)),
                      const SizedBox(width: 8),
                      Text('${task.checklistDone}/${task.checklist.length}', style: NzText.tiny.copyWith(color: c.textMuted)),
                    ]),
                  ],
                  const SizedBox(height: 10),
                  Row(children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.pillDone, shape: BoxShape.circle),
                      child: Text(initialOf(proj.isEmpty ? app.settings.name : proj), style: NzText.tiny.copyWith(fontSize: 9, color: c.pillDoneText)),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: MetaItem(
                        icon: task.isRecurring ? Icons.repeat_rounded : Icons.schedule_rounded,
                        text: task.isDone && task.doneAt != null ? t('tasks.status.done') : dueText(task),
                        color: overdue ? c.danger : null,
                      ),
                    ),
                    if (task.priority >= 2) ...[const SizedBox(width: 6), StatusChip(label: priorityLabel(2), color: c.danger)],
                    const Spacer(),
                    ChainBadge(task),
                    if (task.estimateMin > 0) MetaItem(icon: Icons.hourglass_empty_rounded, text: estText(task.estimateMin)),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Compact line for lists (mobile today/upcoming, my day).
class TaskLine extends StatelessWidget {
  final Task task;
  final DateTime day;
  final bool showTime;
  final bool showProject;
  const TaskLine({super.key, required this.task, required this.day, this.showTime = true, this.showProject = true});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final done = task.isDoneOn(day);
    final proj = projectNameOf(app, task);
    final p = app.projects.byId(task.projectId);
    return Pressable(
      scale: 0.985,
      onTap: () => showTaskEditor(context, task: task),
      onLongPress: () => showSubtasks(context, task),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
        child: Row(children: [
          Container(width: 3, height: 30, margin: const EdgeInsets.only(right: 9), decoration: BoxDecoration(color: priorityColor(c, task.priority), borderRadius: BorderRadius.circular(2))),
          if (task.isFailedOn(day))
            Pressable(onTap: () => app.toggleFailed(task, day: day), child: Icon(Icons.cancel_rounded, size: 26, color: c.danger))
          else
            TaskCheck(done: done, onTap: () => tickTask(context, task, day: day)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedDefaultTextStyle(
                duration: Nz.med,
                style: NzText.bodyStrong.copyWith(color: done ? c.textFaint : c.text, decoration: done ? TextDecoration.lineThrough : null),
                child: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 3),
              Wrap(spacing: 10, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (showProject && proj.isNotEmpty)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: paletteColor(p?.color ?? 0), shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Flexible(child: Text(proj, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textMuted))),
                  ]),
                if (showTime && task.hasTime && task.due != null) MetaItem(icon: Icons.schedule_rounded, text: hm(task.due!)),
                if (task.isOverdue) MetaItem(icon: Icons.history_rounded, text: relativeDay(task.due!, I18n.lang), color: c.danger),
                if (task.isRecurring) MetaItem(icon: Icons.repeat_rounded, text: recurrenceLabel(task.recurrence)),
                if (task.estimateMin > 0) MetaItem(icon: Icons.hourglass_empty_rounded, text: estText(task.estimateMin)),
                if (task.checklist.isNotEmpty) MetaItem(icon: Icons.checklist_rounded, text: '${task.checklistDone}/${task.checklist.length}'),
              ]),
            ]),
          ),
          ChainBadge(task),
          if (task.priority >= 2) ...[const SizedBox(width: 6), StatusChip(label: priorityLabel(2), color: c.danger)],
        ]),
      ),
    );
  }
}

/// Small section label with count ("Overdue · 2").
class SectionLabel extends StatelessWidget {
  final String text;
  final int? count;
  final Color? color;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.count, this.color, this.trailing});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
      child: Row(children: [
        Text(text.toUpperCase(), style: NzText.overline.copyWith(color: color ?? c.textFaint)),
        if (count != null) ...[const SizedBox(width: 8), Text('$count', style: NzText.tiny.copyWith(color: c.textFaint))],
        const Spacer(),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Pop-up menu pill used for project filter and similar choices.
class MenuPill<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final bool active;
  const MenuPill({super.key, required this.label, required this.icon, required this.options, required this.onSelected, this.active = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return PopupMenuButton<T>(
      tooltip: '',
      onSelected: onSelected,
      color: c.panelAlt,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Nz.r2), side: BorderSide(color: c.border)),
      itemBuilder: (_) => [for (final o in options) PopupMenuItem<T>(value: o.$1, child: Text(o.$2, style: NzText.small.copyWith(color: c.text)))],
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.panelAlt,
          borderRadius: BorderRadius.circular(Nz.rPill),
          border: Border.all(color: active ? c.accent.withValues(alpha: 0.6) : c.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: active ? c.accent : c.textMuted),
          const SizedBox(width: 6),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.text))),
          const SizedBox(width: 4),
          Icon(Icons.expand_more_rounded, size: 16, color: c.textMuted),
        ]),
      ),
    );
  }
}
