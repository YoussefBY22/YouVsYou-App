import '../../ui/kit/kit.dart';
import 'rival_metrics.dart';
import 'rival_widgets.dart';

const _iconChoices = ['target', 'quran', 'brain', 'phone_off', 'dumbbell', 'book', 'heart', 'water', 'code', 'sun', 'moon', 'star'];

/// Tab 5 — the bar you hold yourself to.
class StandardsTab extends StatelessWidget {
  final bool wide;
  const StandardsTab({super.key, required this.wide});

  void _reorder(AppState app, List<IdealStandard> list, int from, int to) {
    if (to > from) to--;
    final moved = list.removeAt(from);
    list.insert(to, moved);
    for (var i = 0; i < list.length; i++) {
      if (list[i].order != i.toDouble()) {
        list[i].order = i.toDouble();
        app.ideal.save(list[i]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final list = standardsOf(app);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FadeIn(
        child: Panel(
          child: Row(children: [
            Expanded(child: Text(t('rival.quote'), style: NzText.body.copyWith(color: c.textMuted))),
            const SizedBox(width: 12),
            NzButton(label: t('rival.addStandard'), icon: Icons.add_rounded, kind: BtnKind.solid, small: true, onTap: () => editStandard(context, null)),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: list.length,
        onReorder: (a, b) => _reorder(app, list, a, b),
        proxyDecorator: (child, i, anim) => Material(color: Colors.transparent, child: child),
        itemBuilder: (ctx, i) {
          final s = list[i];
          return Padding(
            key: ValueKey(s.id),
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(Nz.s3, Nz.s3, Nz.s3, Nz.s3),
              onTap: () => editStandard(context, s),
              child: Row(children: [
                ReorderableDragStartListener(index: i, child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.drag_indicator_rounded, size: 20, color: c.textFaint))),
                const SizedBox(width: 4),
                IconTile(iconKey: s.icon, color: s.enabled ? c.pillDone : c.textFaint, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Opacity(
                    opacity: s.enabled ? 1 : 0.5,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(standardTitle(s), style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(fmtTarget(s), style: NzText.small.copyWith(color: c.textMuted)),
                    ]),
                  ),
                ),
                Switch(value: s.enabled, onChanged: (v) {
                  s.enabled = v;
                  app.ideal.save(s);
                }),
              ]),
            ),
          );
        },
      ),
    ]);
  }
}

Future<void> editStandard(BuildContext context, IdealStandard? existing) {
  return showNzSheet<void>(context, title: existing == null ? t('rival.addStandard') : t('rival.editStandard'), maxWidth: 460, builder: (ctx) => _Editor(existing: existing));
}

class _Editor extends StatefulWidget {
  final IdealStandard? existing;
  const _Editor({required this.existing});
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final TextEditingController _title, _target, _unit;
  late bool _lower;
  late String _icon;
  late double _wake;

  IdealStandard? get _s => widget.existing;
  bool get _isWake => _s?.metric == 'wake_time';
  bool get _custom => _s == null || _s!.isCustom;

  @override
  void initState() {
    super.initState();
    final s = _s;
    _title = TextEditingController(text: s == null ? '' : standardTitle(s));
    _target = TextEditingController(text: s == null ? '30' : s.target.round().toString());
    _unit = TextEditingController(text: s?.unit ?? 'min');
    _lower = s?.lowerIsBetter ?? false;
    _icon = s?.icon ?? 'target';
    _wake = s?.target ?? 300;
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.appRead;
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final target = _isWake ? _wake : (double.tryParse(_target.text.trim().replaceAll(',', '.')) ?? 0);
    var s = _s;
    if (s == null) {
      final id = newId();
      final maxOrder = standardsOf(app).fold<double>(0, (p, e) => e.order > p ? e.order : p);
      s = IdealStandard(id: id, title: title, metric: 'custom:$id', target: target, order: maxOrder + 1);
    }
    s
      ..title = title
      ..target = target
      ..icon = _icon
      ..lowerIsBetter = _lower;
    if (_custom) s.unit = _unit.text.trim();
    app.ideal.save(s);
    if (_isWake) app.updateSettings((x) => x.idealWake = minToHm(target));
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final nav = Navigator.of(context);
    if (!await confirm(context, t('rival.deleteStandard'), ok: t('common.delete'), danger: true)) return;
    app.ideal.remove(_s!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(label: t('common.title'), child: NzField(controller: _title, autofocus: _s == null)),
      FieldRow(
        label: t('rival.target'),
        child: _isWake
            ? Align(
                alignment: Alignment.centerLeft,
                child: MiniBtn(
                  icon: Icons.access_time_rounded,
                  label: minToHm(_wake),
                  onTap: () async {
                    final r = await pickTime(context, initial: TimeOfDay(hour: _wake ~/ 60, minute: _wake.toInt() % 60));
                    if (r != null) setState(() => _wake = (r.hour * 60 + r.minute).toDouble());
                  },
                ),
              )
            : NzField(controller: _target, keyboard: const TextInputType.numberWithOptions(decimal: true)),
      ),
      if (_custom) FieldRow(label: t('rival.unit'), child: NzField(controller: _unit, hint: 'min')),
      SwitchRow(title: t('rival.lowerBetter'), value: _lower, onChanged: (v) => setState(() => _lower = v)),
      FieldRow(
        label: t('rival.icon'),
        child: ChoiceRow<String>(values: _iconChoices, selected: _icon, label: (_) => '', icon: NzIcons.of, onSelect: (v) => setState(() => _icon = v)),
      ),
      const SizedBox(height: Nz.s3),
      Row(children: [
        if (_s != null && _custom) ...[
          Expanded(child: NzButton(label: t('common.delete'), kind: BtnKind.danger, onTap: _delete)),
          const SizedBox(width: Nz.s2),
        ],
        Expanded(child: NzButton(label: t('common.save'), kind: BtnKind.solid, onTap: _save)),
      ]),
    ]);
  }
}
