import '../../ui/kit/kit.dart';
import 'task_widgets.dart';

/// Board columns shown in this order.
const boardStatuses = [TaskStatus.todo, TaskStatus.doing, TaskStatus.review, TaskStatus.done, TaskStatus.failed];

String columnTitle(TaskStatus s) => t('tasks.col.${s.name}');

/// Done tasks of the last 7 days (or everything when [all]).
List<Task> visibleDone(List<Task> done, bool all) {
  final out = done.toList()..sort((a, b) => (b.doneAt ?? b.createdAt).compareTo(a.doneAt ?? a.createdAt));
  if (all) return out;
  final lim = DateTime.now().subtract(const Duration(days: 7));
  return out.where((x) => (x.doneAt ?? x.createdAt).isAfter(lim)).toList();
}

/// One kanban column: header with count and "+", cards, optional drag & drop.
class BoardColumn extends StatefulWidget {
  final TaskStatus status;
  final List<Task> tasks; // already filtered / limited
  final int hidden; // done tasks older than 7 days
  final bool showAll;
  final VoidCallback? onToggleAll;
  final bool drag;
  final String? projectId;
  const BoardColumn({super.key, required this.status, required this.tasks, this.hidden = 0, this.showAll = false, this.onToggleAll, this.drag = true, this.projectId});

  @override
  State<BoardColumn> createState() => _BoardColumnState();
}

class _BoardColumnState extends State<BoardColumn> {
  bool _adding = false;
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _submit(String v) {
    final s = v.trim();
    if (s.isNotEmpty) {
      final app = context.appRead;
      final task = app.addTask(s, status: widget.status, projectId: widget.projectId);
      if (widget.status == TaskStatus.done) app.setTaskStatus(task, TaskStatus.done);
    }
    _ctl.clear();
    setState(() => _adding = false);
  }

  Future<void> _moveSheet(Task task) async {
    await showNzSheet<void>(
      context,
      title: task.title,
      builder: (ctx) => ChoiceRow<TaskStatus>(
        values: TaskStatus.values,
        selected: task.status,
        label: statusLabel,
        onSelect: (s) {
          context.appRead.setTaskStatus(task, s);
          Navigator.pop(ctx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final col = statusColor(c, widget.status);
    return DragTarget<Task>(
      onWillAcceptWithDetails: (d) => d.data.status != widget.status,
      onAcceptWithDetails: (d) {
        app.setTaskStatus(d.data, widget.status);
        app.platform.haptic();
      },
      builder: (ctx, cand, _) {
        final hot = cand.isNotEmpty;
        return AnimatedContainer(
          duration: Nz.med,
          curve: Nz.ease,
          constraints: const BoxConstraints(minHeight: 280),
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          decoration: BoxDecoration(
            color: hot ? c.panelAlt : c.panel,
            borderRadius: BorderRadius.circular(Nz.r4),
            border: Border.all(color: hot ? col.withValues(alpha: 0.8) : c.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 2, 10),
              child: Row(children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(columnTitle(widget.status), style: NzText.smallStrong.copyWith(color: c.text)),
                const Spacer(),
                AnimatedNumber(value: widget.tasks.length + widget.hidden * (widget.showAll ? 0 : 1).toDouble(), format: (v) => '${v.round()}', style: NzText.tiny.copyWith(color: c.textMuted)),
                const SizedBox(width: 6),
                Pressable(
                  onTap: () => setState(() => _adding = !_adding),
                  child: AnimatedRotation(turns: _adding ? 0.125 : 0, duration: Nz.fast, child: Icon(Icons.add_rounded, size: 18, color: c.textMuted)),
                ),
              ]),
            ),
            AnimatedSize(
              duration: Nz.med,
              curve: Nz.ease,
              alignment: Alignment.topCenter,
              child: _adding
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: NzField(controller: _ctl, autofocus: true, hint: t('tasks.quickAdd'), onSubmit: _submit),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            for (var i = 0; i < widget.tasks.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FadeIn(
                  key: ValueKey(widget.tasks[i].id),
                  index: i.clamp(0, 6),
                  offset: 8,
                  child: widget.drag ? _draggable(widget.tasks[i]) : GestureDetector(onLongPress: () => _moveSheet(widget.tasks[i]), child: TaskCard(task: widget.tasks[i])),
                ),
              ),
            if (widget.tasks.isEmpty && !_adding)
              Padding(padding: const EdgeInsets.symmetric(vertical: 28), child: Center(child: Text(t('tasks.colEmpty'), style: NzText.small.copyWith(color: c.textFaint)))),
            if (widget.onToggleAll != null && (widget.hidden > 0 || widget.showAll))
              Pressable(
                onTap: widget.onToggleAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(child: Text(widget.showAll ? t('tasks.showRecent') : t('tasks.showAll', {'n': widget.hidden}), style: NzText.small.copyWith(color: c.accent))),
                ),
              ),
          ]),
        );
      },
    );
  }

  Widget _draggable(Task task) {
    return Draggable<Task>(
      data: task,
      maxSimultaneousDrags: 1,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.rotate(angle: 0.02, child: SizedBox(width: 280, child: Opacity(opacity: 0.94, child: TaskCard(task: task, onTap: () {})))),
      ),
      childWhenDragging: Opacity(opacity: 0.28, child: TaskCard(task: task, onTap: () {})),
      child: TaskCard(task: task),
    );
  }
}
