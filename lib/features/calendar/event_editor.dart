import '../../ui/kit/kit.dart';

/// Create or edit a calendar event / time block.
Future<void> showEventEditor(BuildContext context, {CalEvent? event, DateTime? start}) async {
  await showNzSheet<void>(
    context,
    title: event == null ? t('calendar.newEvent') : t('calendar.editEvent'),
    builder: (ctx) => _EventForm(event: event, start: start),
  );
}

class _EventForm extends StatefulWidget {
  final CalEvent? event;
  final DateTime? start;
  const _EventForm({this.event, this.start});
  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late DateTime _date;
  late TimeOfDay _from;
  late TimeOfDay _to;
  late int _spanDays; // multi-day events keep their length
  bool _allDay = false;
  EventKind _kind = EventKind.event;
  Recurrence _rec = Recurrence.none;
  int _color = 3;
  Area _area = Area.life;
  int _remind = 10;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    if (e != null) {
      _title = TextEditingController(text: e.title);
      _notes = TextEditingController(text: e.notes);
      _date = dateOnly(e.start);
      _from = TimeOfDay(hour: e.start.hour, minute: e.start.minute);
      _to = TimeOfDay(hour: e.end.hour, minute: e.end.minute);
      _spanDays = dateOnly(e.end).difference(dateOnly(e.start)).inDays;
      _allDay = e.allDay;
      _kind = e.kind;
      _rec = e.recurrence;
      _color = e.color;
      _area = e.area;
      _remind = e.remindMin;
    } else {
      _title = TextEditingController();
      _notes = TextEditingController();
      var s = widget.start;
      if (s == null) {
        final n = DateTime.now();
        s = DateTime(n.year, n.month, n.day, n.hour, n.minute < 30 ? 30 : 60);
      }
      _date = dateOnly(s);
      _from = TimeOfDay(hour: s.hour, minute: s.minute);
      final end = s.add(const Duration(hours: 1));
      _to = TimeOfDay(hour: end.hour, minute: end.minute);
      _spanDays = 0;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime _at(DateTime d, TimeOfDay t) => DateTime(d.year, d.month, d.day, t.hour, t.minute);

  void _save() {
    final app = context.appRead;
    final title = _title.text.trim();
    if (title.isEmpty) {
      toast(context, t('calendar.needTitle'));
      return;
    }
    DateTime s, e;
    if (_allDay) {
      s = _date;
      e = DateTime(_date.year, _date.month, _date.day + _spanDays, 23, 59);
    } else {
      s = _at(_date, _from);
      final endDay = DateTime(_date.year, _date.month, _date.day + _spanDays);
      e = _at(endDay, _to);
      if (!e.isAfter(s)) e = s.add(const Duration(hours: 1));
    }
    final ev = widget.event ??
        CalEvent(id: newId(), title: title, start: s, end: e);
    ev
      ..title = title
      ..start = s
      ..end = e
      ..allDay = _allDay
      ..kind = _kind
      ..color = _color
      ..notes = _notes.text.trim()
      ..recurrence = _rec
      ..remindMin = _remind
      ..area = _area;
    app.events.save(ev);
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirm(context, t('calendar.deleteTitle'), body: t('common.deleteConfirm'), ok: t('common.delete'), danger: true);
    if (!ok || !mounted) return;
    context.appRead.events.remove(widget.event!.id);
    Navigator.of(context).pop();
  }

  Widget _pill(String text, IconData icon, VoidCallback onTap) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: c.textMuted),
          const SizedBox(width: 8),
          Text(text, style: NzText.bodyStrong.copyWith(color: c.text)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = I18n.lang;
    String tod(TimeOfDay x) => '${two(x.hour)}:${two(x.minute)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _title, hint: t('calendar.titleHint'), autofocus: widget.event == null),
      const SizedBox(height: 14),
      ChoiceRow<EventKind>(
        values: EventKind.values,
        selected: _kind,
        label: (k) => t('calendar.ek.${k.name}'),
        onSelect: (k) => setState(() => _kind = k),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        _pill(longDate(_date, lang), Icons.event_rounded, () async {
          final d = await pickDate(context, initial: _date);
          if (d != null) setState(() => _date = dateOnly(d));
        }),
        if (!_allDay) ...[
          _pill(tod(_from), Icons.schedule_rounded, () async {
            final x = await pickTime(context, initial: _from);
            if (x == null) return;
            setState(() {
              final len = (_to.hour * 60 + _to.minute) - (_from.hour * 60 + _from.minute);
              _from = x;
              if (len > 0) {
                final m = (x.hour * 60 + x.minute + len).clamp(0, 24 * 60 - 1);
                _to = TimeOfDay(hour: m ~/ 60, minute: m % 60);
              }
            });
          }),
          _pill(tod(_to), Icons.arrow_forward_rounded, () async {
            final x = await pickTime(context, initial: _to);
            if (x != null) setState(() => _to = x);
          }),
        ],
      ]),
      SwitchRow(title: t('calendar.allDay'), value: _allDay, onChanged: (v) => setState(() => _allDay = v)),
      FieldRow(
        label: t('calendar.repeat'),
        child: ChoiceRow<Recurrence>(
          values: Recurrence.values,
          selected: _rec,
          label: (r) => t('calendar.rec.${r.name}'),
          onSelect: (r) => setState(() => _rec = r),
        ),
      ),
      FieldRow(
        label: t('calendar.color'),
        child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < Nz.palette.length; i++)
            Pressable(
              scale: 0.85,
              onTap: () => setState(() => _color = i),
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: paletteColor(i),
                  shape: BoxShape.circle,
                  border: Border.all(color: _color == i ? c.text : Colors.transparent, width: 2),
                ),
                child: _color == i ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFF111112)) : null,
              ),
            ),
        ]),
      ),
      FieldRow(
        label: t('calendar.area'),
        child: ChoiceRow<Area>(
          values: Area.values,
          selected: _area,
          label: (a) => t('common.${a.name}'),
          onSelect: (a) => setState(() => _area = a),
        ),
      ),
      FieldRow(
        label: t('calendar.reminder'),
        child: ChoiceRow<int>(
          values: const [-1, 5, 10, 30, 60],
          selected: _remind,
          label: (m) => m < 0 ? t('common.none') : '$m ${t('common.min')}',
          onSelect: (m) => setState(() => _remind = m),
        ),
      ),
      FieldRow(label: t('common.notes'), child: NzField(controller: _notes, maxLines: 4, hint: t('calendar.notesHint'))),
      const SizedBox(height: 14),
      Row(children: [
        if (widget.event != null) ...[
          NzButton(label: t('common.delete'), kind: BtnKind.danger, icon: Icons.delete_outline_rounded, onTap: _delete),
          const SizedBox(width: 8),
        ],
        Expanded(child: NzButton(label: t('common.save'), icon: Icons.check_rounded, expand: true, onTap: _save)),
      ]),
    ]);
  }
}
