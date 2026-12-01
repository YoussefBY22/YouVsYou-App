import '../../ui/kit/kit.dart';
import 'ideal_day.dart';
import 'rival_metrics.dart';
import 'rival_widgets.dart';
import 'rival_yourday.dart';

const _presets = ['Push', 'Pull', 'Legs', 'Calisthenics', 'Cardio', 'Full body'];

/// Tab 2 — the ideal day next to your real day.
class IdealDayTab extends StatelessWidget {
  final bool wide;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  const IdealDayTab({super.key, required this.wide, required this.day, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final plan = idealPlan(app, day, tr: t);
    final yours = yourDay(app, day);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FadeIn(child: const IdealSettingsPanel()),
      const SizedBox(height: 12),
      FadeIn(index: 1, child: DayNav(day: day, onChanged: onDay)),
      const SizedBox(height: 12),
      FadeIn(index: 2, child: wide ? SideBySideTimeline(day: day, plan: plan, yours: yours) : MobileTimeline(day: day, plan: plan, yours: yours)),
    ]);
  }
}

// ───────────────────────── settings row ─────────────────────────

class IdealSettingsPanel extends StatelessWidget {
  const IdealSettingsPanel({super.key});

  Future<void> _wake(BuildContext context) async {
    final app = context.appRead;
    final cur = parseHm(app.settings.idealWake, 300);
    final r = await pickTime(context, initial: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (r == null) return;
    final min = r.hour * 60 + r.minute;
    app.updateSettings((s) => s.idealWake = minToHm(min));
    final std = app.ideal.byId('std-wake');
    if (std != null) {
      std.target = min.toDouble();
      app.ideal.save(std);
    }
  }

  Future<void> _train(BuildContext context, int weekday) {
    final app = context.appRead;
    final ctl = TextEditingController();
    return showNzSheet<void>(
      context,
      title: weekdayName(weekday, app.settings.lang),
      maxWidth: 420,
      builder: (ctx) {
        void set(String v) {
          final r = trainingRotation(app);
          r[weekday - 1] = v;
          saveTrainingRotation(app, r);
          Navigator.of(ctx).pop();
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ChoiceRow<String>(values: ['', ..._presets], selected: null, label: (v) => v.isEmpty ? t('rival.restDay') : v, onSelect: set),
          const SizedBox(height: Nz.s3),
          NzField(controller: ctl, hint: t('rival.customType'), onSubmit: (v) => set(v.trim())),
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final s = app.settings;
    final rot = trainingRotation(app);
    final lang = s.lang;
    return Panel(
      title: t('rival.idealSettings'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 24, runSpacing: 4, children: [
          FieldRow(label: t('rival.idealWake'), child: MiniBtn(icon: Icons.wb_sunny_rounded, label: s.idealWake, onTap: () => _wake(context))),
          FieldRow(
            label: t('rival.focus'),
            child: ChoiceRow<String>(
              values: const ['career', 'business', 'learning'],
              selected: s.idealFocus,
              label: (v) => t('rival.focus.$v'),
              onSelect: (v) => app.updateSettings((x) => x.idealFocus = v),
            ),
          ),
        ]),
        FieldRow(
          label: t('rival.rotation'),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (var wd = 1; wd <= 7; wd++)
              Pressable(
                onTap: () => _train(context, wd),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: rot[wd - 1].isEmpty ? c.panelAlt : c.pillIdle,
                    borderRadius: BorderRadius.circular(Nz.rPill),
                    border: Border.all(color: c.border),
                  ),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${weekdayName(wd, lang, short: true)}  ', style: NzText.tiny.copyWith(color: c.textMuted)),
                    TextSpan(text: rot[wd - 1].isEmpty ? '—' : rot[wd - 1], style: NzText.smallStrong.copyWith(color: c.text)),
                  ])),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────── desktop: side by side ─────────────────────────

const _hourH = 46.0;
const _fromMin = 240; // 04:00
const _toMin = 1440;

class SideBySideTimeline extends StatelessWidget {
  final DateTime day;
  final List<IdealBlock> plan;
  final List<YourItem> yours;
  const SideBySideTimeline({super.key, required this.day, required this.plan, required this.yours});

  double _y(DateTime t) {
    final m = t.difference(day).inMinutes.clamp(_fromMin, _toMin);
    return (m - _fromMin) / 60 * _hourH;
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final totalH = (_toMin - _fromMin) / 60 * _hourH;
    final now = DateTime.now();
    final isToday = sameDay(day, now);
    return Panel(
      padding: const EdgeInsets.fromLTRB(Nz.s4, Nz.s4, Nz.s4, Nz.s4),
      child: Column(children: [
        Row(children: [
          const SizedBox(width: 48),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(Nz.rPill)),
              child: Text(t('rival.ideal').toUpperCase(), style: NzText.overline.copyWith(color: const Color(0xFF1A1206))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(Nz.rPill)),
              child: Text(t('rival.you').toUpperCase(), style: NzText.overline.copyWith(color: c.text)),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: totalH + 8,
          child: LayoutBuilder(builder: (context, box) {
            final colW = (box.maxWidth - 48 - 12) / 2;
            Widget block(DateTime s, DateTime e, Widget Function(double h) child, double left) {
              final top = _y(s), h = (_y(e) - top - 2).clamp(14.0, totalH);
              return Positioned(left: left, top: top, width: colW, height: h, child: child(h));
            }

            return Stack(children: [
              for (var h = 4; h <= 24; h++)
                Positioned(
                  left: 0,
                  right: 0,
                  top: (h - 4) * _hourH,
                  child: Row(children: [
                    SizedBox(width: 48, child: Text('${two(h % 24)}:00', style: NzText.tiny.copyWith(color: c.textFaint))),
                    Expanded(child: Container(height: 1, color: c.border.withValues(alpha: 0.6))),
                  ]),
                ),
              for (final b in plan.where((b) => b.end.difference(day).inMinutes > _fromMin))
                block(b.start, b.end, (h) => _IdealCell(block: b, h: h, match: blockMatch(app, day, b)), 48),
              for (final y in yours.where((y) => y.end.difference(day).inMinutes > _fromMin))
                block(y.start, y.end.isAfter(y.start) ? y.end : y.start.add(const Duration(minutes: 15)), (h) => _YourCell(item: y, h: h), 48 + colW + 12),
              if (isToday)
                Positioned(
                  left: 40,
                  right: 0,
                  top: _y(now),
                  child: Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)),
                    Expanded(child: Container(height: 1.5, color: c.accent)),
                  ]),
                ),
            ]);
          }),
        ),
      ]),
    );
  }
}

class _IdealCell extends StatelessWidget {
  final IdealBlock block;
  final double h;
  final bool? match;
  const _IdealCell({required this.block, required this.h, this.match});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = kindColor(block.kind);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 8, 3),
      decoration: BoxDecoration(
        color: col.withValues(alpha: block.fixed ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(Nz.r1),
        border: Border(left: BorderSide(color: col, width: 3)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(block.title, style: NzText.smallStrong.copyWith(color: c.text, height: 1.1), maxLines: h > 40 ? 2 : 1, overflow: TextOverflow.ellipsis),
            if (h > 32) Text('${hm(block.start)}–${hm(block.end)}', style: NzText.tiny.copyWith(color: c.textMuted), maxLines: 1),
          ]),
        ),
        if (match != null) Icon(match! ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 15, color: match! ? c.success : c.danger),
      ]),
    );
  }
}

class _YourCell extends StatelessWidget {
  final YourItem item;
  final double h;
  const _YourCell({required this.item, required this.h});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = item.good == false ? c.danger : (item.good == true ? c.success : c.pillDone);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 8, 3),
      decoration: BoxDecoration(
        color: c.panelAlt,
        borderRadius: BorderRadius.circular(Nz.r1),
        border: Border(left: BorderSide(color: col, width: 3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(item.title, style: NzText.smallStrong.copyWith(color: c.text, height: 1.1), maxLines: 1, overflow: TextOverflow.ellipsis),
        if (h > 32) Text(item.sub.isEmpty ? '${hm(item.start)}–${hm(item.end)}' : item.sub, style: NzText.tiny.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

// ───────────────────────── mobile: one vertical timeline ─────────────────────────

class MobileTimeline extends StatelessWidget {
  final DateTime day;
  final List<IdealBlock> plan;
  final List<YourItem> yours;
  const MobileTimeline({super.key, required this.day, required this.plan, required this.yours});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final now = DateTime.now();
    final shown = plan.where((b) => b.kind != IdealKind.sleep || b.start.hour != 0).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        padding: const EdgeInsets.fromLTRB(Nz.s3, Nz.s4, Nz.s4, Nz.s2),
        child: Column(children: [
          for (var i = 0; i < shown.length; i++) _row(context, c, app, shown[i], now, i == shown.length - 1),
        ]),
      ),
      const SizedBox(height: 12),
      if (yours.isNotEmpty)
        Panel(
          title: t('rival.yourDay'),
          child: Column(children: [
            for (final y in yours)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(width: 46, child: Text(hm(y.start), style: NzText.small.copyWith(color: c.textMuted))),
                  Container(width: 3, height: 30, decoration: BoxDecoration(color: y.good == false ? c.danger : (y.good == true ? c.success : c.pillDone), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(y.title, style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (y.sub.isNotEmpty) Text(y.sub, style: NzText.tiny.copyWith(color: c.textMuted)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
    ]);
  }

  Widget _row(BuildContext context, NzColors c, AppState app, IdealBlock b, DateTime now, bool last) {
    final col = kindColor(b.kind);
    final match = blockMatch(app, day, b, now: now);
    final live = b.contains(now);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 46, child: Padding(padding: const EdgeInsets.only(top: 12), child: Text(hm(b.start), style: NzText.small.copyWith(color: live ? c.text : c.textMuted)))),
        SizedBox(
          width: 18,
          child: Column(children: [
            const SizedBox(height: 14),
            Container(width: 9, height: 9, decoration: BoxDecoration(color: col, shape: BoxShape.circle, border: live ? Border.all(color: c.text, width: 2) : null)),
            if (!last) Expanded(child: Container(width: 1.5, color: c.border)),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: live ? c.panelAlt : Colors.transparent,
                borderRadius: BorderRadius.circular(Nz.r2),
                border: Border.all(color: live ? c.accent : Colors.transparent),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b.title, style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text([fmtMin(b.minutes), if (b.detail.isNotEmpty) b.detail].join(' · '), style: NzText.tiny.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                if (match != null) Icon(match ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 20, color: match ? c.success : c.danger),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
