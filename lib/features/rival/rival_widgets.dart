import '../../ui/kit/kit.dart';
import 'ideal_day.dart';
import 'ideal_defaults.dart';
import 'rival_metrics.dart';

// ───────────────────────── formatting ─────────────────────────

String standardTitle(IdealStandard s) => defaultTitles[s.id] == s.title ? t('rival.std.${s.id}') : s.title;

String fmtMin(num m) => fmtDuration(Duration(minutes: m.round()));

String fmtValue(IdealStandard s, double? v) {
  if (v == null) return '—';
  switch (s.metric) {
    case 'prayers_on_time':
    case 'prayers_mosque':
      return '${v.round()}/5';
    case 'wake_time':
      return minToHm(v);
    case 'sleep_min':
      return fmtMin(v);
    case 'habits_pct':
    case 'tasks_pct':
    case 'spend_vs_allowance':
      return '${v.round()}%';
    case 'trained':
      return v >= 1 ? '✓' : '✗';
    default:
      return s.unit == 'min' ? fmtMin(v) : '${v.round()}${s.unit.isEmpty ? '' : ' ${s.unit}'}';
  }
}

String fmtTarget(IdealStandard s) {
  final exact = s.metric.startsWith('prayers') || s.metric == 'trained' || s.metric.endsWith('_pct') && s.target >= 100;
  return '${s.lowerIsBetter ? '≤ ' : (exact ? '' : '≥ ')}${fmtValue(s, s.target)}';
}

Color scoreColor(NzColors c, double score) => score >= 0.999 ? c.success : (score >= 0.5 ? c.bronze : c.danger);

String dayLabel(BuildContext context, DateTime d) => longDate(d, context.app.settings.lang);

String placeLabel(String p) => I18n.has('rival.place.$p') ? t('rival.place.$p') : p;

Color kindColor(IdealKind k) => switch (k) {
      IdealKind.prayer => paletteColor(4),
      IdealKind.deepWork => paletteColor(0),
      IdealKind.work => paletteColor(3),
      IdealKind.meeting => paletteColor(5),
      IdealKind.training => paletteColor(6),
      IdealKind.quran => paletteColor(7),
      IdealKind.family => paletteColor(8),
      IdealKind.review => paletteColor(9),
      IdealKind.sleep => paletteColor(2),
      IdealKind.commute => paletteColor(9),
      IdealKind.meal => paletteColor(1),
      IdealKind.rest => paletteColor(9),
    };

// ───────────────────────── small controls ─────────────────────────

class MiniBtn extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;
  const MiniBtn({super.key, this.label, this.icon, this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) Icon(icon, size: 14, color: c.textMuted),
          if (icon != null && label != null) const SizedBox(width: 5),
          if (label != null) Text(label!, style: NzText.smallStrong.copyWith(color: c.text)),
        ]),
      ),
    );
  }
}

Future<void> editNumber(BuildContext context, {required String title, double? initial, required ValueChanged<double?> onSave}) {
  final ctl = TextEditingController(text: initial == null ? '' : initial.round().toString());
  void save(BuildContext ctx) {
    final raw = ctl.text.trim().replaceAll(',', '.');
    onSave(raw.isEmpty ? null : double.tryParse(raw));
    Navigator.of(ctx).pop();
  }

  return showNzSheet<void>(
    context,
    title: title,
    maxWidth: 380,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: ctl, keyboard: const TextInputType.numberWithOptions(decimal: true), autofocus: true, onSubmit: (_) => save(ctx)),
      const SizedBox(height: Nz.s3),
      Row(children: [
        Expanded(child: NzButton(label: t('common.cancel'), kind: BtnKind.ghost, onTap: () => Navigator.of(ctx).pop())),
        const SizedBox(width: Nz.s2),
        Expanded(child: NzButton(label: t('common.save'), kind: BtnKind.solid, onTap: () => save(ctx))),
      ]),
    ]),
  );
}

/// Quick input of a manually-tracked metric for [day] (stepper, number or time).
class MetricInput extends StatelessWidget {
  final IdealStandard standard;
  final DateTime day;
  final double? value;
  const MetricInput({super.key, required this.standard, required this.day, this.value});

  @override
  Widget build(BuildContext context) {
    final app = context.appRead;
    final key = standard.metric;
    void set(double? v) => app.setDayValue(day, key, v);
    if (key == 'wake_time') {
      return MiniBtn(
        icon: Icons.access_time_rounded,
        label: value == null ? t('rival.setTime') : minToHm(value!),
        onTap: () async {
          final r = await pickTime(context, initial: const TimeOfDay(hour: 5, minute: 0));
          if (r != null) set((r.hour * 60 + r.minute).toDouble());
        },
      );
    }
    final step = key == 'sleep_min' ? 15 : 5;
    final big = key == 'sleep_min' ? 60 : 15;
    double next(int d) => ((value ?? 0) + d).clamp(0, 1440).toDouble();
    return Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
      MiniBtn(label: '−$step', onTap: () => set(next(-step))),
      MiniBtn(label: '+$step', onTap: () => set(next(step))),
      MiniBtn(label: '+$big', onTap: () => set(next(big))),
      MiniBtn(
        icon: Icons.edit_rounded,
        onTap: () => editNumber(context, title: standardTitle(standard), initial: value, onSave: set),
      ),
    ]);
  }
}

/// ‹ Tuesday 1 December › [Today]
class DayNav extends StatelessWidget {
  final DateTime day;
  final ValueChanged<DateTime> onChanged;
  const DayNav({super.key, required this.day, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final isToday = sameDay(day, today());
    return Row(children: [
      NzIconButton(icon: Icons.chevron_left_rounded, onTap: () => onChanged(day.subtract(const Duration(days: 1))), size: 38),
      Expanded(
        child: Pressable(
          onTap: () async {
            final d = await pickDate(context, initial: day);
            if (d != null) onChanged(dateOnly(d));
          },
          child: Column(children: [
            Text(longDate(day, lang), style: NzText.h3.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(relativeDay(day, lang), style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        ),
      ),
      NzIconButton(icon: Icons.chevron_right_rounded, onTap: () => onChanged(day.add(const Duration(days: 1))), size: 38),
      if (!isToday) ...[
        const SizedBox(width: Nz.s2),
        NzButton(label: t('common.today'), kind: BtnKind.ghost, small: true, onTap: () => onChanged(today())),
      ],
    ]);
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 4, 0, 8), child: Overline(text));
}
