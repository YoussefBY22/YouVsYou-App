import 'package:flutter/services.dart';

import '../../ui/kit/kit.dart';
import 'project_widgets.dart';

/// Create or edit a project.
Future<void> showProjectEditor(BuildContext context, {Project? project}) async {
  await showNzSheet<void>(
    context,
    title: project == null ? t('projects.new') : t('projects.edit'),
    builder: (ctx) => _ProjectForm(project: project),
  );
}

class _ProjectForm extends StatefulWidget {
  final Project? project;
  const _ProjectForm({this.project});
  @override
  State<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends State<_ProjectForm> {
  late final TextEditingController _name;
  late final TextEditingController _sub;
  late final TextEditingController _desc;
  late final TextEditingController _budget;
  late ProjectKind _kind;
  late ProjectStatus _status;
  late int _color;
  late Area _area;
  DateTime? _start;
  DateTime? _end;
  late bool _manual;
  late double _progress;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _name = TextEditingController(text: p?.name ?? '');
    _sub = TextEditingController(text: p?.subtitle ?? '');
    _desc = TextEditingController(text: p?.description ?? '');
    _budget = TextEditingController(text: (p?.budget ?? 0) > 0 ? '${p!.budget % 1 == 0 ? p.budget.toInt() : p.budget}' : '');
    _kind = p?.kind ?? ProjectKind.personal;
    _status = p?.status ?? ProjectStatus.active;
    _color = p?.color ?? context.appRead.projects.length % Nz.palette.length;
    _area = p?.area ?? Area.life;
    _start = p?.start ?? (p == null ? today() : null);
    _end = p?.end;
    _manual = p?.manualProgress != null;
    _progress = p?.manualProgress ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _sub.dispose();
    _desc.dispose();
    _budget.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast(context, t('projects.nameRequired'));
      return;
    }
    final app = context.appRead;
    final p = widget.project ?? Project(id: newId(), name: name);
    p
      ..name = name
      ..subtitle = _sub.text.trim()
      ..description = _desc.text.trim()
      ..kind = _kind
      ..status = _status
      ..color = _color
      ..area = _area
      ..start = _start
      ..end = _end
      ..budget = double.tryParse(_budget.text.replaceAll(',', '.')) ?? 0
      ..manualProgress = _manual ? _progress : null;
    app.projects.save(p);
    Navigator.of(context).pop();
  }

  Widget _dateBtn(NzColors c, DateTime? d, String hint, ValueChanged<DateTime?> on) {
    return Expanded(
      child: Pressable(
        onTap: () async {
          final r = await pickDate(context, initial: d ?? today());
          if (r != null) on(dateOnly(r));
        },
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
          child: Row(children: [
            Icon(Icons.event_rounded, size: 16, color: c.textMuted),
            const SizedBox(width: 8),
            Expanded(child: Text(d == null ? hint : shortDate(d, I18n.lang) + (d.year != DateTime.now().year ? ' ${d.year}' : ''), style: NzText.small.copyWith(color: d == null ? c.textFaint : c.text))),
            if (d != null) Pressable(onTap: () => on(null), child: Icon(Icons.close_rounded, size: 16, color: c.textMuted)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _name, hint: t('projects.nameHint'), autofocus: widget.project == null),
      const SizedBox(height: 8),
      NzField(controller: _sub, hint: t('projects.subtitleHint')),
      FieldRow(label: t('projects.kindLabel'), child: ChoiceRow<ProjectKind>(values: ProjectKind.values, selected: _kind, label: kindLabel, onSelect: (k) => setState(() => _kind = k))),
      FieldRow(label: t('projects.statusLabel'), child: ChoiceRow<ProjectStatus>(values: ProjectStatus.values, selected: _status, label: pStatusLabel, onSelect: (s) => setState(() => _status = s))),
      FieldRow(
        label: t('projects.color'),
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < Nz.palette.length; i++)
            Pressable(
              scale: 0.85,
              onTap: () => setState(() => _color = i),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: Nz.palette[i], shape: BoxShape.circle, border: Border.all(color: i == _color ? c.text : Colors.transparent, width: 2.2)),
                child: i == _color ? const Icon(Icons.check_rounded, size: 16, color: Colors.black) : null,
              ),
            ),
        ]),
      ),
      FieldRow(label: t('projects.dates'), child: Row(children: [_dateBtn(c, _start, t('projects.start'), (d) => setState(() => _start = d)), const SizedBox(width: 8), _dateBtn(c, _end, t('projects.end'), (d) => setState(() => _end = d))])),
      FieldRow(label: t('projects.area'), child: ChoiceRow<Area>(values: Area.values, selected: _area, label: (a) => t('common.${a.name}'), onSelect: (a) => setState(() => _area = a))),
      FieldRow(
        label: t('projects.budget'),
        hint: t('projects.budgetHint'),
        child: NzField(controller: _budget, hint: '0', keyboard: const TextInputType.numberWithOptions(decimal: true), formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))], icon: Icons.payments_outlined),
      ),
      SwitchRow(title: t('projects.manual'), subtitle: t('projects.manualHint'), value: _manual, onChanged: (v) => setState(() => _manual = v)),
      AnimatedSize(
        duration: Nz.med,
        curve: Nz.ease,
        alignment: Alignment.topCenter,
        child: !_manual
            ? const SizedBox(width: double.infinity)
            : Row(children: [
                Expanded(child: Slider(value: _progress, onChanged: (v) => setState(() => _progress = (v * 20).round() / 20))),
                SizedBox(width: 44, child: Text(pct(_progress), textAlign: TextAlign.end, style: NzText.smallStrong.copyWith(color: c.text))),
              ]),
      ),
      FieldRow(label: t('projects.description'), child: NzField(controller: _desc, hint: t('projects.descriptionHint'), maxLines: 5)),
      const SizedBox(height: Nz.s3),
      NzButton(label: t('common.save'), expand: true, onTap: _save),
    ]);
  }
}
