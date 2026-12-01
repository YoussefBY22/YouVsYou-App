import '../../ui/kit/kit.dart';

/// Create or edit a goal.
Future<void> showGoalEditor(BuildContext context, {Goal? goal}) async {
  await showNzSheet<void>(
    context,
    title: goal == null ? t('goals.new') : t('goals.edit'),
    maxWidth: 600,
    builder: (_) => _GoalForm(goal: goal),
  );
}

class _GoalForm extends StatefulWidget {
  final Goal? goal;
  const _GoalForm({this.goal});
  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late final TextEditingController _title, _why, _target, _current, _unit;
  late String _icon;
  late int _color;
  late GoalHorizon _horizon;
  DateTime? _deadline;
  late Set<String> _projects, _habits;
  String? _savings;
  late bool _done;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _title = TextEditingController(text: g?.title ?? '');
    _why = TextEditingController(text: g?.why ?? '');
    _target = TextEditingController(text: g == null || g.target == 0 ? '' : _n(g.target));
    _current = TextEditingController(text: g == null || g.target == 0 ? '' : _n(g.current));
    _unit = TextEditingController(text: g?.unit ?? '');
    _icon = g?.icon ?? 'target';
    _color = g?.color ?? 0;
    _horizon = g?.horizon ?? GoalHorizon.year;
    _deadline = g?.deadline;
    _projects = {...?g?.projectIds};
    _habits = {...?g?.habitIds};
    _savings = g?.savingsId;
    _done = g?.done ?? false;
  }

  String _n(double v) => v == v.roundToDouble() ? v.round().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [_title, _why, _target, _current, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      toast(context, t('goals.titleRequired'));
      return;
    }
    final app = context.appRead;
    final g = widget.goal ?? Goal(id: newId(), title: title);
    g
      ..title = title
      ..why = _why.text.trim()
      ..icon = _icon
      ..color = _color
      ..horizon = _horizon
      ..target = double.tryParse(_target.text.replaceAll(',', '.')) ?? 0
      ..current = double.tryParse(_current.text.replaceAll(',', '.')) ?? 0
      ..unit = _unit.text.trim()
      ..deadline = _deadline
      ..projectIds = _projects.toList()
      ..habitIds = _habits.toList()
      ..savingsId = _savings
      ..done = _done;
    app.goals.save(g);
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirm(context, t('goals.deleteTitle'), body: t('goals.deleteBody'), ok: t('common.delete'), danger: true);
    if (!ok || !mounted) return;
    context.appRead.goals.remove(widget.goal!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final projects = app.projects.all.where((p) => !p.archived).toList();
    final habits = app.habits.all.where((h) => !h.archived).toList();
    final savings = app.savings.all.where((s) => !s.archived).toList();
    final color = paletteColor(_color);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _title, hint: t('goals.titleHint'), autofocus: widget.goal == null),
      const SizedBox(height: Nz.s3),
      NzField(controller: _why, hint: t('goals.whyHint'), maxLines: 3),
      FieldRow(
        label: t('goals.icon'),
        child: SizedBox(
          height: 132,
          child: SingleChildScrollView(
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final k in NzIcons.all.keys)
                Pressable(
                  scale: 0.9,
                  onTap: () => setState(() => _icon = k),
                  child: AnimatedContainer(
                    duration: Nz.fast,
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: k == _icon ? color.withValues(alpha: 0.2) : c.panelAlt,
                      borderRadius: BorderRadius.circular(Nz.r2),
                      border: Border.all(color: k == _icon ? color : c.border),
                    ),
                    child: Icon(NzIcons.of(k), size: 19, color: k == _icon ? color : c.textMuted),
                  ),
                ),
            ]),
          ),
        ),
      ),
      FieldRow(
        label: t('goals.color'),
        child: Wrap(spacing: 10, runSpacing: 8, children: [
          for (var i = 0; i < Nz.palette.length; i++)
            Pressable(
              scale: 0.85,
              onTap: () => setState(() => _color = i),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Nz.palette[i],
                  shape: BoxShape.circle,
                  border: Border.all(color: i == _color ? c.text : Colors.transparent, width: 2),
                ),
                child: i == _color ? const Icon(Icons.check_rounded, size: 16, color: Colors.black) : null,
              ),
            ),
        ]),
      ),
      FieldRow(
        label: t('goals.horizon'),
        child: ChoiceRow<GoalHorizon>(
          values: GoalHorizon.values,
          selected: _horizon,
          label: (h) => t('goals.h.${h.name}'),
          onSelect: (h) => setState(() => _horizon = h),
        ),
      ),
      FieldRow(
        label: t('goals.numeric'),
        hint: t('goals.numericHint'),
        child: Row(children: [
          Expanded(child: NzField(controller: _current, hint: t('goals.current'), keyboard: const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 8),
          Expanded(child: NzField(controller: _target, hint: t('goals.target'), keyboard: const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 8),
          Expanded(child: NzField(controller: _unit, hint: t('goals.unit'))),
        ]),
      ),
      FieldRow(
        label: t('goals.deadline'),
        child: Row(children: [
          NzButton(
            label: _deadline == null ? t('goals.setDate') : '${shortDate(_deadline!, app.settings.lang)} ${_deadline!.year}',
            icon: Icons.event_rounded,
            kind: BtnKind.ghost,
            small: true,
            onTap: () async {
              final d = await pickDate(context, initial: _deadline);
              if (d != null) setState(() => _deadline = d);
            },
          ),
          if (_deadline != null) ...[
            const SizedBox(width: 8),
            NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => _deadline = null)),
          ],
        ]),
      ),
      if (projects.isNotEmpty)
        FieldRow(
          label: t('goals.linkProjects'),
          child: _multi(projects.map((p) => (p.id, p.name, paletteColor(p.color))).toList(), _projects),
        ),
      if (habits.isNotEmpty)
        FieldRow(
          label: t('goals.linkHabits'),
          child: _multi(habits.map((h) => (h.id, h.name, paletteColor(h.color))).toList(), _habits),
        ),
      if (savings.isNotEmpty)
        FieldRow(
          label: t('goals.linkSavings'),
          child: ChoiceRow<String?>(
            values: [null, ...savings.map((s) => s.id)],
            selected: _savings,
            label: (id) => id == null ? t('common.none') : (app.savings.byId(id)?.name ?? ''),
            onSelect: (id) => setState(() => _savings = id),
          ),
        ),
      if (widget.goal != null) SwitchRow(title: t('goals.markDone'), value: _done, onChanged: (v) => setState(() => _done = v), icon: Icons.check_circle_outline_rounded),
      const SizedBox(height: Nz.s4),
      Row(children: [
        if (widget.goal != null) ...[
          NzButton(label: t('common.delete'), icon: Icons.delete_outline_rounded, kind: BtnKind.danger, onTap: _delete),
          const SizedBox(width: 8),
        ],
        Expanded(child: NzButton(label: t('common.save'), expand: true, onTap: _save)),
      ]),
    ]);
  }

  Widget _multi(List<(String, String, Color)> items, Set<String> selected) {
    final c = NzColors.of(context);
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final (id, name, col) in items)
        Pressable(
          onTap: () => setState(() => selected.contains(id) ? selected.remove(id) : selected.add(id)),
          child: AnimatedContainer(
            duration: Nz.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected.contains(id) ? col.withValues(alpha: 0.18) : c.panelAlt,
              borderRadius: BorderRadius.circular(Nz.rPill),
              border: Border.all(color: selected.contains(id) ? col : c.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(selected.contains(id) ? Icons.check_rounded : Icons.add_rounded, size: 14, color: selected.contains(id) ? col : c.textMuted),
              const SizedBox(width: 5),
              Text(name, style: NzText.smallStrong.copyWith(color: selected.contains(id) ? c.text : c.textMuted)),
            ]),
          ),
        ),
    ]);
  }
}
