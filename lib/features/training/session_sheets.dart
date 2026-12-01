import '../../ui/kit/kit.dart';
import 'training_logic.dart';

const _typeIcons = ['dumbbell', 'calisthenics', 'boxing', 'run', 'walk', 'stretch', 'meditation', 'gym', 'bolt', 'heart', 'target', 'spark'];
const _feelIcons = [
  Icons.sentiment_very_dissatisfied_rounded,
  Icons.sentiment_dissatisfied_rounded,
  Icons.sentiment_neutral_rounded,
  Icons.sentiment_satisfied_rounded,
  Icons.sentiment_very_satisfied_rounded,
];

/// 1..5 feel selector.
class FeelPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const FeelPicker({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(children: [
      for (var i = 1; i <= 5; i++)
        Expanded(
          child: Pressable(
            onTap: () => onChanged(value == i ? 0 : i),
            child: AnimatedContainer(
              duration: Nz.fast,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 46,
              decoration: BoxDecoration(
                color: value == i ? c.accent : c.panelAlt,
                borderRadius: BorderRadius.circular(Nz.r2),
                border: Border.all(color: value == i ? Colors.transparent : c.border),
              ),
              child: Icon(_feelIcons[i - 1], size: 24, color: value == i ? Colors.black : c.textMuted),
            ),
          ),
        ),
    ]);
  }
}

class _PrRow {
  final ex = TextEditingController();
  final val = TextEditingController();
  String unit = 'reps';
  void dispose() {
    ex.dispose();
    val.dispose();
  }
}

/// Finish sheet: feel, note, optional performances. Pops true after saving.
class FinishSheet extends StatefulWidget {
  final WorkoutSession session;
  const FinishSheet({super.key, required this.session});
  @override
  State<FinishSheet> createState() => _FinishSheetState();
}

class _FinishSheetState extends State<FinishSheet> {
  int feel = 0;
  final note = TextEditingController();
  final rows = <_PrRow>[];

  @override
  void dispose() {
    note.dispose();
    for (final r in rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _save() {
    final app = context.appRead;
    final s = widget.session;
    for (final r in rows) {
      final ex = r.ex.text.trim();
      final v = parsePrValue(r.val.text, r.unit);
      if (ex.isEmpty || v == null || v <= 0) continue;
      app.prs.save(PersonalRecord(id: newId(), exercise: ex, value: v, unit: r.unit, lowerIsBetter: lowerIsBetterFor(r.unit), date: DateTime.now(), sessionId: s.id));
    }
    app.finishWorkout(s, feel: feel, note: note.text.trim());
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final sugg = exerciseSuggestions(context.app.prs.all);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(label: t('training.feel'), child: FeelPicker(value: feel, onChanged: (v) => setState(() => feel = v))),
      FieldRow(label: t('common.notes'), child: NzField(controller: note, hint: t('training.notePh'), maxLines: 3)),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: Text(t('training.logPerf'), style: NzText.smallStrong.copyWith(color: c.textMuted))),
        NzButton(label: t('training.addRow'), icon: Icons.add_rounded, kind: BtnKind.ghost, small: true, onTap: () => setState(() => rows.add(_PrRow()))),
      ]),
      for (final r in rows) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(flex: 3, child: NzField(controller: r.ex, hint: t('training.exercise'), onChanged: (_) => setState(() {}))),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: NzField(controller: r.val, hint: t('training.value'), keyboard: const TextInputType.numberWithOptions(decimal: true))),
              const SizedBox(width: 4),
              NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => rows.remove(r))),
            ]),
            const SizedBox(height: 8),
            ChoiceRow<String>(values: prUnits, selected: r.unit, label: (u) => u, onSelect: (u) => setState(() => r.unit = u)),
            if (sugg.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final sg in sugg.where((e) => r.ex.text.isEmpty || (e.toLowerCase().contains(r.ex.text.toLowerCase()) && e.toLowerCase() != r.ex.text.toLowerCase())).take(5))
                  Pressable(
                    onTap: () {
                      r.ex.text = sg;
                      final last = prHistory(context.appRead.prs.all, sg);
                      if (last.isNotEmpty) r.unit = last.last.unit;
                      setState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                      child: Text(sg, style: NzText.tiny.copyWith(color: c.textMuted)),
                    ),
                  ),
              ]),
            ],
          ]),
        ),
      ],
      const SizedBox(height: 18),
      NzButton(label: t('training.saveSession'), icon: Icons.check_rounded, expand: true, onTap: _save),
    ]);
  }
}

/// Session detail: edit note/feel, delete.
Future<void> showSessionDetail(BuildContext context, WorkoutSession s) =>
    showNzSheet<void>(context, title: t('training.session'), builder: (_) => _SessionDetail(session: s));

class _SessionDetail extends StatefulWidget {
  final WorkoutSession session;
  const _SessionDetail({required this.session});
  @override
  State<_SessionDetail> createState() => _SessionDetailState();
}

class _SessionDetailState extends State<_SessionDetail> {
  late int feel = widget.session.feel;
  late final note = TextEditingController(text: widget.session.note);

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final s = widget.session;
    final type = app.workoutTypes.byId(s.typeId);
    final lang = I18n.lang;
    final prs = app.prs.all.where((p) => p.sessionId == s.id).toList();
    Widget stat(String v, String l) => Expanded(
          child: Column(children: [
            Text(v, style: NzText.number(22).copyWith(color: c.text)),
            const SizedBox(height: 4),
            Text(l, style: NzText.tiny.copyWith(color: c.textMuted)),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconTile(iconKey: type?.icon ?? 'dumbbell', color: paletteColor(type?.color ?? 0), size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(type?.name ?? t('training.workout'), style: NzText.h3.copyWith(color: c.text)),
            Text('${longDate(s.start, lang)} · ${hm(s.start)}', style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        stat(fmtHm(s.duration), t('training.total')),
        stat(fmtHm(s.activeTime), t('training.active')),
        stat(s.restCount == 0 ? '-' : fmtClockSec((s.restSec / s.restCount).round()), t('training.avgRest')),
        stat('${s.restCount}', t('training.sets')),
      ]),
      if (s.rests.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < s.rests.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
              child: Text(t('training.setChip', {'n': i + 1, 't': fmtClockSec(s.rests[i])}), style: NzText.tiny.copyWith(color: c.text)),
            ),
        ]),
      ],
      if (prs.isNotEmpty) ...[
        const SizedBox(height: 14),
        for (final p in prs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Icon(Icons.emoji_events_rounded, size: 15, color: c.accent),
              const SizedBox(width: 8),
              Expanded(child: Text(p.exercise, style: NzText.small.copyWith(color: c.text))),
              Text(fmtPrValue(p.value, p.unit), style: NzText.smallStrong.copyWith(color: c.text)),
            ]),
          ),
      ],
      const SizedBox(height: 10),
      FieldRow(label: t('training.feel'), child: FeelPicker(value: feel, onChanged: (v) => setState(() => feel = v))),
      FieldRow(label: t('common.notes'), child: NzField(controller: note, maxLines: 3, hint: t('training.notePh'))),
      const SizedBox(height: 14),
      Row(children: [
        NzButton(
          label: t('common.delete'),
          kind: BtnKind.danger,
          onTap: () async {
            final nav = Navigator.of(context);
            final ok = await confirm(context, t('training.deleteSession'), ok: t('common.delete'), danger: true);
            if (!ok) return;
            app.workouts.remove(s.id);
            nav.pop();
          },
        ),
        const Spacer(),
        NzButton(
          label: t('common.save'),
          onTap: () {
            s
              ..feel = feel
              ..note = note.text.trim();
            app.workouts.save(s);
            Navigator.of(context).pop();
          },
        ),
      ]),
    ]);
  }
}

/// Create / edit a workout type.
Future<void> showTypeEditor(BuildContext context, {WorkoutType? type}) =>
    showNzSheet<void>(context, title: type == null ? t('training.newType') : t('training.editType'), builder: (_) => _TypeEditor(type: type));

class _TypeEditor extends StatefulWidget {
  final WorkoutType? type;
  const _TypeEditor({this.type});
  @override
  State<_TypeEditor> createState() => _TypeEditorState();
}

class _TypeEditorState extends State<_TypeEditor> {
  late final name = TextEditingController(text: widget.type?.name ?? '');
  late String icon = widget.type?.icon ?? 'dumbbell';
  late int color = widget.type?.color ?? 0;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _save() {
    final n = name.text.trim();
    if (n.isEmpty) return;
    final app = context.appRead;
    final tp = widget.type ?? WorkoutType(id: newId(), name: n, order: DateTime.now().millisecondsSinceEpoch.toDouble());
    tp
      ..name = n
      ..icon = icon
      ..color = color;
    app.workoutTypes.save(tp);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(label: t('common.title'), child: NzField(controller: name, autofocus: true, hint: t('training.typeName'), onSubmit: (_) => _save())),
      FieldRow(
        label: t('training.icon'),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in _typeIcons)
            Pressable(
              onTap: () => setState(() => icon = k),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: icon == k ? paletteColor(color).withValues(alpha: 0.2) : c.panelAlt,
                  borderRadius: BorderRadius.circular(Nz.r2),
                  border: Border.all(color: icon == k ? paletteColor(color) : c.border),
                ),
                child: Icon(NzIcons.of(k), size: 22, color: icon == k ? paletteColor(color) : c.textMuted),
              ),
            ),
        ]),
      ),
      FieldRow(
        label: t('training.color'),
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < Nz.palette.length; i++)
            Pressable(
              onTap: () => setState(() => color = i),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: Nz.palette[i], shape: BoxShape.circle, border: Border.all(color: color == i ? c.text : Colors.transparent, width: 2)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      NzButton(label: t('common.save'), expand: true, onTap: _save),
    ]);
  }
}

/// Rename / archive / reorder workout types.
Future<void> showManageTypes(BuildContext context) => showNzSheet<void>(context, title: t('training.manageTypes'), builder: (_) => const _ManageTypes());

class _ManageTypes extends StatelessWidget {
  const _ManageTypes();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final types = [...app.workoutTypes.all]..sort((a, b) => a.order.compareTo(b.order));
    void move(int i, int d) {
      final j = i + d;
      if (j < 0 || j >= types.length) return;
      final a = types[i], b = types[j];
      final tmp = a.order;
      if (a.order == b.order) {
        a.order = b.order + d;
      } else {
        a.order = b.order;
        b.order = tmp;
      }
      app.workoutTypes.save(a);
      app.workoutTypes.save(b);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < types.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Opacity(
            opacity: types[i].archived ? 0.5 : 1,
            child: Row(children: [
              Pressable(
                onTap: () => showTypeEditor(context, type: types[i]),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconTile(iconKey: types[i].icon, color: paletteColor(types[i].color), size: 36),
                  const SizedBox(width: 10),
                  ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: Text(types[i].name, style: NzText.bodyStrong.copyWith(color: c.text), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              const Spacer(),
              NzIconButton(icon: Icons.keyboard_arrow_up_rounded, size: 30, onTap: i == 0 ? null : () => move(i, -1)),
              const SizedBox(width: 4),
              NzIconButton(icon: Icons.keyboard_arrow_down_rounded, size: 30, onTap: i == types.length - 1 ? null : () => move(i, 1)),
              const SizedBox(width: 4),
              NzIconButton(
                icon: types[i].archived ? Icons.unarchive_rounded : Icons.archive_outlined,
                size: 30,
                tooltip: types[i].archived ? t('training.restore') : t('training.archive'),
                onTap: () {
                  types[i].archived = !types[i].archived;
                  app.workoutTypes.save(types[i]);
                },
              ),
            ]),
          ),
        ),
      const SizedBox(height: 12),
      NzButton(label: t('training.customType'), icon: Icons.add_rounded, kind: BtnKind.ghost, onTap: () => showTypeEditor(context)),
    ]);
  }
}
