import '../../ui/kit/kit.dart';

const habitIconKeys = [
  'spark', 'target', 'star', 'bolt', 'heart', 'water', 'book', 'quran', 'mosque', 'moon', 'sun', 'bed', 'meditation', 'walk',
  'run', 'dumbbell', 'boxing', 'stretch', 'calisthenics', 'phone_off', 'code', 'language', 'pen', 'brain', 'apple', 'no_sugar', 'cold', 'family',
];

/// Create or edit a habit.
Future<void> showHabitEditor(BuildContext context, {Habit? habit}) =>
    showNzSheet<void>(context, title: habit == null ? t('habits.newHabit') : t('habits.editHabit'), builder: (_) => _HabitEditor(habit: habit));

class Stepper2 extends StatelessWidget {
  final int value;
  final int min, max;
  final ValueChanged<int> onChanged;
  const Stepper2({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 99});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      NzIconButton(icon: Icons.remove_rounded, size: 34, onTap: value > min ? () => onChanged(value - 1) : null),
      SizedBox(width: 44, child: Text('$value', textAlign: TextAlign.center, style: NzText.number(20).copyWith(color: c.text))),
      NzIconButton(icon: Icons.add_rounded, size: 34, onTap: value < max ? () => onChanged(value + 1) : null),
    ]);
  }
}

class _HabitEditor extends StatefulWidget {
  final Habit? habit;
  const _HabitEditor({this.habit});
  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  late final name = TextEditingController(text: widget.habit?.name ?? '');
  late final unit = TextEditingController(text: widget.habit?.unit ?? '');
  late String icon = widget.habit?.icon ?? 'spark';
  late int color = widget.habit?.color ?? 0;
  late HabitFreq freq = widget.habit?.freq ?? HabitFreq.daily;
  late Set<int> days = {...(widget.habit?.days ?? [1, 2, 3, 4, 5])};
  late int perWeek = widget.habit?.perWeek ?? 3;
  late int target = widget.habit?.target ?? 1;
  late String? reminder = widget.habit?.reminder;
  late Area area = widget.habit?.area ?? Area.life;
  late bool archived = widget.habit?.archived ?? false;

  @override
  void dispose() {
    name.dispose();
    unit.dispose();
    super.dispose();
  }

  String _freqLabel(HabitFreq f) => switch (f) {
        HabitFreq.daily => t('habits.freqDaily'),
        HabitFreq.weekdays => t('habits.freqWeekdays'),
        HabitFreq.custom => t('habits.freqCustom'),
        HabitFreq.timesPerWeek => t('habits.freqTimes'),
      };

  Future<void> _pickReminder() async {
    TimeOfDay? init;
    if (reminder != null) {
      final p = reminder!.split(':');
      init = TimeOfDay(hour: int.tryParse(p[0]) ?? 8, minute: int.tryParse(p[1]) ?? 0);
    }
    final r = await pickTime(context, initial: init ?? const TimeOfDay(hour: 8, minute: 0));
    if (r != null) setState(() => reminder = '${two(r.hour)}:${two(r.minute)}');
  }

  void _save() {
    final n = name.text.trim();
    if (n.isEmpty) return;
    final app = context.appRead;
    final h = widget.habit ?? Habit(id: newId(), name: n, order: DateTime.now().millisecondsSinceEpoch.toDouble());
    h
      ..name = n
      ..icon = icon
      ..color = color
      ..freq = freq
      ..days = (days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : days).toList()
      ..perWeek = perWeek
      ..target = target
      ..unit = unit.text.trim()
      ..reminder = reminder
      ..area = area
      ..archived = archived;
    app.habits.save(h);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = paletteColor(color);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(label: t('common.title'), child: NzField(controller: name, autofocus: widget.habit == null, hint: t('habits.namePh'), onSubmit: (_) => _save())),
      FieldRow(
        label: t('habits.icon'),
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final k in habitIconKeys)
            Pressable(
              onTap: () => setState(() => icon = k),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: icon == k ? col.withValues(alpha: 0.2) : c.panelAlt,
                  borderRadius: BorderRadius.circular(Nz.r2),
                  border: Border.all(color: icon == k ? col : c.border),
                ),
                child: Icon(NzIcons.of(k), size: 20, color: icon == k ? col : c.textMuted),
              ),
            ),
        ]),
      ),
      FieldRow(
        label: t('habits.color'),
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < Nz.palette.length; i++)
            Pressable(
              onTap: () => setState(() => color = i),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: Nz.palette[i], shape: BoxShape.circle, border: Border.all(color: color == i ? c.text : Colors.transparent, width: 2)),
              ),
            ),
        ]),
      ),
      FieldRow(label: t('habits.frequency'), child: ChoiceRow<HabitFreq>(values: HabitFreq.values, selected: freq, label: _freqLabel, onSelect: (v) => setState(() => freq = v))),
      if (freq == HabitFreq.custom)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            for (var d = 1; d <= 7; d++)
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => days.contains(d) ? days.remove(d) : days.add(d)),
                  child: AnimatedContainer(
                    duration: Nz.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: days.contains(d) ? c.pillDone : c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: days.contains(d) ? Colors.transparent : c.border)),
                    child: Text(weekdayName(d, I18n.lang, short: true).substring(0, 2), style: NzText.smallStrong.copyWith(color: days.contains(d) ? c.pillDoneText : c.textMuted)),
                  ),
                ),
              ),
          ]),
        ),
      if (freq == HabitFreq.timesPerWeek)
        FieldRow(label: t('habits.perWeek'), child: Align(alignment: Alignment.centerLeft, child: Stepper2(value: perWeek, min: 1, max: 7, onChanged: (v) => setState(() => perWeek = v)))),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(flex: 2, child: FieldRow(label: t('habits.target'), child: Align(alignment: Alignment.centerLeft, child: Stepper2(value: target, onChanged: (v) => setState(() => target = v))))),
        Expanded(flex: 2, child: FieldRow(label: t('habits.unit'), child: NzField(controller: unit, hint: t('habits.unitPh')))),
      ]),
      FieldRow(
        label: t('habits.reminder'),
        child: Row(children: [
          ChoiceRow<bool>(values: const [false, true], selected: reminder != null, label: (v) => v ? (reminder ?? t('habits.setTime')) : t('common.none'), icon: (v) => v ? Icons.notifications_none_rounded : null, onSelect: (v) {
            if (v) {
              _pickReminder();
            } else {
              setState(() => reminder = null);
            }
          }),
        ]),
      ),
      FieldRow(label: t('habits.area'), child: ChoiceRow<Area>(values: Area.values, selected: area, label: (a) => a == Area.work ? t('common.work') : t('common.life'), onSelect: (v) => setState(() => area = v))),
      if (widget.habit != null) SwitchRow(title: t('habits.archive'), value: archived, onChanged: (v) => setState(() => archived = v), icon: Icons.archive_outlined),
      const SizedBox(height: 14),
      Row(children: [
        if (widget.habit != null) ...[
          NzButton(
            label: t('common.delete'),
            kind: BtnKind.danger,
            onTap: () async {
              final nav = Navigator.of(context);
              final app = context.appRead;
              final ok = await confirm(context, t('habits.deleteConfirm'), body: t('habits.deleteBody'), ok: t('common.delete'), danger: true);
              if (!ok) return;
              app.habits.remove(widget.habit!.id);
              nav.pop();
            },
          ),
          const SizedBox(width: 10),
        ],
        Expanded(child: NzButton(label: t('common.save'), expand: true, onTap: _save)),
      ]),
    ]);
  }
}
