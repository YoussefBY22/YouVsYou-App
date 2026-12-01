import '../../ui/kit/kit.dart';
import 'sleep_widgets.dart';

/// Add a night (log == null) or edit an existing one.
Future<void> showSleepEditor(BuildContext context, {SleepLog? log}) =>
    showNzSheet<void>(context, title: log == null ? t('sleep.addNight') : t('sleep.editNight'), maxWidth: 480, builder: (_) => _SleepEditor(log: log));

class _SleepEditor extends StatefulWidget {
  final SleepLog? log;
  const _SleepEditor({this.log});
  @override
  State<_SleepEditor> createState() => _SleepEditorState();
}

class _SleepEditorState extends State<_SleepEditor> {
  late DateTime bed = widget.log?.bed ?? DateTime(today().year, today().month, today().day - 1, 23, 30);
  late DateTime wake = widget.log?.wake ?? DateTime(today().year, today().month, today().day, 7, 0);
  late int quality = widget.log?.quality ?? 0;
  late final note = TextEditingController(text: widget.log?.note ?? '');

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isBed) async {
    final cur = isBed ? bed : wake;
    final d = await pickDate(context, initial: cur);
    if (d == null) return;
    setState(() {
      final n = DateTime(d.year, d.month, d.day, cur.hour, cur.minute);
      isBed ? bed = n : wake = n;
    });
  }

  Future<void> _pickTime(bool isBed) async {
    final cur = isBed ? bed : wake;
    final r = await pickTime(context, initial: TimeOfDay(hour: cur.hour, minute: cur.minute));
    if (r == null) return;
    setState(() {
      final n = DateTime(cur.year, cur.month, cur.day, r.hour, r.minute);
      isBed ? bed = n : wake = n;
    });
  }

  void _save() {
    if (!wake.isAfter(bed)) {
      toast(context, t('sleep.invalid'));
      return;
    }
    final app = context.appRead;
    final l = widget.log ?? SleepLog(id: newId(), bed: bed);
    l
      ..bed = bed
      ..wake = wake
      ..quality = quality
      ..note = note.text.trim();
    app.sleep.save(l);
    Navigator.of(context).pop();
  }

  Widget _when(NzColors c, String label, DateTime d, bool isBed) => FieldRow(
        label: label,
        child: Row(children: [
          Expanded(child: _chip(c, Icons.calendar_today_rounded, '${shortDate(d, I18n.lang)} ${d.year}', () => _pickDate(isBed))),
          const SizedBox(width: 8),
          Expanded(child: _chip(c, Icons.schedule_rounded, hm(d), () => _pickTime(isBed))),
        ]),
      );

  Widget _chip(NzColors c, IconData i, String s, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
          child: Row(children: [Icon(i, size: 16, color: c.textMuted), const SizedBox(width: 8), Text(s, style: NzText.bodyStrong.copyWith(color: c.text))]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final dur = wake.difference(bed);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _when(c, t('sleep.bed'), bed, true),
      _when(c, t('sleep.wake'), wake, false),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(dur.isNegative || dur == Duration.zero ? t('sleep.invalid') : t('sleep.durationIs', {'d': fmtDuration(dur)}), style: NzText.small.copyWith(color: dur.isNegative ? c.danger : c.textMuted)),
      ),
      FieldRow(
        label: t('sleep.quality'),
        child: Row(children: [
          for (var i = 1; i <= 5; i++)
            Pressable(
              onTap: () => setState(() => quality = quality == i ? 0 : i),
              child: Padding(padding: const EdgeInsets.only(right: 8), child: Icon(i <= quality ? Icons.star_rounded : Icons.star_outline_rounded, size: 34, color: i <= quality ? c.accent : c.textFaint)),
            ),
        ]),
      ),
      FieldRow(label: t('common.notes'), child: NzField(controller: note, maxLines: 3)),
      const SizedBox(height: 14),
      Row(children: [
        if (widget.log != null) ...[
          NzButton(
            label: t('common.delete'),
            kind: BtnKind.danger,
            onTap: () async {
              final nav = Navigator.of(context);
              final app = context.appRead;
              final ok = await confirm(context, t('sleep.deleteConfirm'), ok: t('common.delete'), danger: true);
              if (!ok) return;
              app.sleep.remove(widget.log!.id);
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

// keep the import used even if quality stars are only referenced elsewhere
// ignore: unused_element
Widget _stars(NzColors c, int q) => qualityStars(c, q);
