import 'package:flutter/services.dart';

import '../../ui/kit/kit.dart';
import 'task_widgets.dart';

/// Create or edit a task.
Future<void> showTaskEditor(BuildContext context, {Task? task, String? projectId, DateTime? due}) async {
  await showNzSheet<void>(
    context,
    title: task == null ? t('tasks.new') : t('tasks.edit'),
    builder: (ctx) => _TaskForm(task: task, projectId: projectId, due: due),
  );
}

class _CheckItem {
  bool done;
  final TextEditingController ctl;
  _CheckItem(this.done, String text) : ctl = TextEditingController(text: text);
}

class _TaskForm extends StatefulWidget {
  final Task? task;
  final String? projectId;
  final DateTime? due;
  const _TaskForm({this.task, this.projectId, this.due});
  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  final _custom = TextEditingController();
  final _newItem = TextEditingController();
  late String _projectId;
  DateTime? _date;
  TimeOfDay? _time;
  late int _priority;
  late TaskStatus _status;
  late List<String> _deps;
  late Recurrence _rec;
  late Area _area;
  late int _est;
  final List<_CheckItem> _items = [];

  static const _estChips = [15, 30, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    final tk = widget.task;
    _title = TextEditingController(text: tk?.title ?? '');
    _notes = TextEditingController(text: tk?.notes ?? '');
    _projectId = tk?.projectId ?? widget.projectId ?? '';
    final d = tk?.due ?? widget.due;
    _date = d == null ? null : dateOnly(d);
    if (tk != null && tk.hasTime && tk.due != null) _time = TimeOfDay(hour: tk.due!.hour, minute: tk.due!.minute);
    if (tk == null && widget.due != null && (widget.due!.hour != 0 || widget.due!.minute != 0)) {
      _time = TimeOfDay(hour: widget.due!.hour, minute: widget.due!.minute);
    }
    _priority = tk?.priority ?? 1;
    _status = tk?.status ?? TaskStatus.todo;
    _deps = [...?tk?.dependsOn];
    _rec = tk?.recurrence ?? Recurrence.none;
    _area = tk?.area ?? (widget.projectId != null ? (context.appRead.projects.byId(widget.projectId)?.area ?? Area.life) : Area.life);
    _est = tk?.estimateMin ?? 0;
    if (_est > 0 && !_estChips.contains(_est)) _custom.text = '$_est';
    for (final c in tk?.checklist ?? const <String>[]) {
      _items.add(_CheckItem(c.startsWith('1|'), c.contains('|') ? c.substring(c.indexOf('|') + 1) : c));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _custom.dispose();
    _newItem.dispose();
    for (final i in _items) {
      i.ctl.dispose();
    }
    super.dispose();
  }

  String get _dateKey {
    if (_date == null) return 'none';
    if (sameDay(_date!, today())) return 'today';
    if (sameDay(_date!, today().add(const Duration(days: 1)))) return 'tomorrow';
    return 'pick';
  }

  Future<void> _pickDate() async {
    final d = await pickDate(context, initial: _date ?? today());
    if (d != null) setState(() => _date = dateOnly(d));
  }

  void _setDateKey(String k) {
    switch (k) {
      case 'none':
        setState(() {
          _date = null;
          _time = null;
        });
      case 'today':
        setState(() => _date = today());
      case 'tomorrow':
        setState(() => _date = today().add(const Duration(days: 1)));
      default:
        _pickDate();
    }
  }

  void _addItem() {
    final s = _newItem.text.trim();
    if (s.isEmpty) return;
    setState(() => _items.add(_CheckItem(false, s)));
    _newItem.clear();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      toast(context, t('tasks.titleRequired'));
      return;
    }
    _addItem();
    final app = context.appRead;
    final tk = widget.task ?? Task(id: newId(), title: title, order: DateTime.now().millisecondsSinceEpoch.toDouble());
    tk
      ..title = title
      ..notes = _notes.text.trim()
      ..projectId = _projectId.isEmpty ? null : _projectId
      ..priority = _priority
      ..recurrence = _rec
      ..area = _area
      ..estimateMin = _est
      ..dependsOn = _deps;
    if (_date != null) {
      tk.hasTime = _time != null;
      tk.due = DateTime(_date!.year, _date!.month, _date!.day, _time?.hour ?? 0, _time?.minute ?? 0);
    } else {
      tk.due = null;
      tk.hasTime = false;
    }
    if (tk.status != _status || widget.task == null) {
      tk.status = _status;
      tk.doneAt = _status == TaskStatus.done || _status == TaskStatus.failed ? DateTime.now() : null;
    }
    tk.checklist = [for (final i in _items) if (i.ctl.text.trim().isNotEmpty) '${i.done ? 1 : 0}|${i.ctl.text.trim()}'];
    app.tasks.save(tk);
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirm(context, t('tasks.deleteTitle'), ok: t('common.delete'), danger: true);
    if (!ok || !mounted) return;
    context.appRead.deleteTask(widget.task!.id);
    Navigator.of(context).pop();
  }

  /// Tasks this one can wait for: same project, not recurring, no cycle.
  List<Task> _candidates(AppState app) {
    final me = widget.task?.id;
    bool leadsToMe(Task o, Set<String> seen) {
      if (me == null || !seen.add(o.id)) return false;
      if (o.dependsOn.contains(me)) return true;
      return o.dependsOn.any((id) => app.tasks.byId(id) != null && leadsToMe(app.tasks.byId(id)!, seen));
    }

    final l = app.tasks.all
        .where((o) => o.id != me && !o.isRecurring && (_deps.contains(o.id) || (!o.isClosed && (o.projectId ?? '') == _projectId && !leadsToMe(o, {}))))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return l.take(12).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final projects = app.projects.all.where((p) => !p.archived || p.id == _projectId).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _title, hint: t('tasks.titleHint'), autofocus: widget.task == null, onSubmit: (_) => _save()),
      const SizedBox(height: 4),
      FieldRow(
        label: t('tasks.project'),
        child: ChoiceRow<String>(
          values: ['', ...projects.map((p) => p.id)],
          selected: _projectId,
          wrap: false,
          label: (id) => id.isEmpty ? t('common.none') : (app.projects.byId(id)?.name ?? '—'),
          color: (id) => id.isEmpty ? c.pillDone : paletteColor(app.projects.byId(id)?.color ?? 0),
          onSelect: (id) => setState(() {
            _projectId = id;
            final p = app.projects.byId(id);
            if (p != null && widget.task == null) _area = p.area;
          }),
        ),
      ),
      FieldRow(
        label: t('tasks.due'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ChoiceRow<String>(
            values: const ['today', 'tomorrow', 'pick', 'none'],
            selected: _dateKey,
            label: (k) => switch (k) {
              'today' => t('common.today'),
              'tomorrow' => t('common.tomorrow'),
              'none' => t('tasks.noDate'),
              _ => _dateKey == 'pick' ? shortDate(_date!, I18n.lang) : t('tasks.pickDate'),
            },
            icon: (k) => k == 'pick' ? Icons.event_rounded : null,
            onSelect: _setDateKey,
          ),
          AnimatedSize(
            duration: Nz.med,
            curve: Nz.ease,
            alignment: Alignment.topLeft,
            child: _date == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Pressable(
                        onTap: () async {
                          final r = await pickTime(context, initial: _time);
                          if (r != null) setState(() => _time = r);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(color: _time != null ? c.pillDone : c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.schedule_rounded, size: 15, color: _time != null ? c.pillDoneText : c.textMuted),
                            const SizedBox(width: 6),
                            Text(_time != null ? '${two(_time!.hour)}:${two(_time!.minute)}' : t('tasks.addTime'), style: NzText.smallStrong.copyWith(color: _time != null ? c.pillDoneText : c.text)),
                          ]),
                        ),
                      ),
                      if (_time != null) ...[const SizedBox(width: 6), NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => _time = null))],
                    ]),
                  ),
          ),
        ]),
      ),
      FieldRow(
        label: t('tasks.priority'),
        child: ChoiceRow<int>(
          values: const [0, 1, 2],
          selected: _priority,
          label: priorityLabel,
          color: (p) => priorityColor(c, p),
          onSelect: (p) => setState(() => _priority = p),
        ),
      ),
      FieldRow(
        label: t('tasks.statusLabel'),
        child: ChoiceRow<TaskStatus>(values: TaskStatus.values, selected: _status, label: statusLabel, color: (s) => s == TaskStatus.todo ? c.pillDone : statusColor(c, s), onSelect: (s) => setState(() => _status = s)),
      ),
      if (_candidates(app).isNotEmpty)
        FieldRow(
          label: t('tasks.after'),
          hint: t('tasks.afterHint'),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final o in _candidates(app))
              Pressable(
                onTap: () => setState(() => _deps.contains(o.id) ? _deps.remove(o.id) : _deps.add(o.id)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: _deps.contains(o.id) ? c.pillDone : c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                  child: Text(o.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: _deps.contains(o.id) ? c.pillDoneText : c.text)),
                ),
              ),
          ]),
        ),
      FieldRow(
        label: t('tasks.repeat'),
        child: ChoiceRow<Recurrence>(values: Recurrence.values, selected: _rec, label: recurrenceLabel, onSelect: (r) => setState(() => _rec = r)),
      ),
      FieldRow(
        label: t('tasks.area'),
        child: ChoiceRow<Area>(values: Area.values, selected: _area, label: (a) => t('common.${a.name}'), onSelect: (a) => setState(() => _area = a)),
      ),
      FieldRow(
        label: t('tasks.estimate'),
        child: Row(children: [
          Expanded(
            child: ChoiceRow<int>(
              values: _estChips,
              selected: _estChips.contains(_est) ? _est : null,
              label: estText,
              onSelect: (v) => setState(() {
                _est = _est == v ? 0 : v;
                _custom.clear();
              }),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: NzField(
              controller: _custom,
              hint: t('common.min'),
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) => setState(() => _est = int.tryParse(v) ?? 0),
            ),
          ),
        ]),
      ),
      FieldRow(
        label: t('tasks.subtasksTitle'),
        child: Column(children: [
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                TaskCheck(done: _items[i].done, size: 22, onTap: () => setState(() => _items[i].done = !_items[i].done)),
                const SizedBox(width: 10),
                Expanded(child: NzField(controller: _items[i].ctl)),
                const SizedBox(width: 6),
                NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => _items.removeAt(i))),
              ]),
            ),
          Row(children: [
            Expanded(child: NzField(controller: _newItem, hint: t('tasks.addItem'), icon: Icons.add_rounded, onSubmit: (_) => _addItem())),
            const SizedBox(width: 6),
            NzIconButton(icon: Icons.check_rounded, size: 40, onTap: _addItem),
          ]),
        ]),
      ),
      FieldRow(label: t('common.notes'), child: NzField(controller: _notes, hint: t('tasks.notesHint'), maxLines: 4)),
      const SizedBox(height: Nz.s3),
      Row(children: [
        if (widget.task != null) ...[NzButton(label: t('common.delete'), icon: Icons.delete_outline_rounded, kind: BtnKind.danger, onTap: _delete), const SizedBox(width: 8)],
        Expanded(child: NzButton(label: t('common.save'), expand: true, onTap: _save)),
      ]),
    ]);
  }
}
