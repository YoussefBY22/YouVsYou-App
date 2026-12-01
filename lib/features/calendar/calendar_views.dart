import 'dart:math' as math;

import '../../ui/kit/kit.dart';
import 'calendar_data.dart';
import 'event_editor.dart';

/// Month grid with dots (phone) or titles (desktop) per day.
class MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onDay;
  final bool tall;
  const MonthGrid({super.key, required this.month, required this.selected, required this.onDay, this.tall = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final first = startOfMonth(month);
    final gridStart = startOfWeek(first);
    final weeks = ((first.weekday - 1 + daysInMonth(first)) / 7).ceil();
    final lang = app.settings.lang;
    final t0 = today();
    final st = app.settings;

    return Column(children: [
      Row(children: [
        for (var i = 1; i <= 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(weekdayName(i, lang, short: true).toUpperCase(), textAlign: TextAlign.center, style: NzText.overline.copyWith(color: c.textFaint)),
            ),
          ),
      ]),
      for (var w = 0; w < weeks; w++)
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(builder: (context) {
                final d = addDays(gridStart, w * 7 + i);
                final inMonth = d.month == month.month;
                final items = calItemsForDay(app, d, prayers: false, work: false);
                final isToday = sameDay(d, t0);
                final isSel = sameDay(d, selected);
                final workDay = st.workEnabled && st.workDays.contains(d.weekday);
                final kinds = <Color>[];
                for (final it in items) {
                  final col = calColor(c, it);
                  if (kinds.length < 4 && !kinds.contains(col)) kinds.add(col);
                }
                return Pressable(
                  scale: 0.96,
                  onTap: () => onDay(d),
                  child: AnimatedContainer(
                    duration: Nz.fast,
                    height: tall ? 104 : 54,
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isSel ? c.panelAlt : (workDay && inMonth ? c.panelAlt.withValues(alpha: 0.35) : Colors.transparent),
                      borderRadius: BorderRadius.circular(Nz.r2),
                      border: Border.all(color: isToday ? c.accent : (isSel ? c.textFaint : c.border.withValues(alpha: 0.6))),
                    ),
                    child: Column(crossAxisAlignment: tall ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
                      Text('${d.day}', style: NzText.number(tall ? 15 : 14, w: isToday ? FontWeight.w700 : FontWeight.w500).copyWith(color: isToday ? c.accent : (inMonth ? c.text : c.textFaint))),
                      const Spacer(),
                      if (tall)
                        for (final it in items.take(2))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(children: [
                              Container(width: 4, height: 4, decoration: BoxDecoration(color: calColor(c, it), shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Expanded(child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(fontSize: 10, color: c.textMuted))),
                            ]),
                          ),
                      if (tall && items.length > 2) Text('+${items.length - 2}', style: NzText.tiny.copyWith(fontSize: 10, color: c.textFaint))
                      else if (!tall)
                        SizedBox(
                          height: 6,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              for (final k in kinds) Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: k, shape: BoxShape.circle)),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                );
              }),
            ),
        ]),
    ]);
  }
}

/// Phone: 7 date tiles with dots; tap selects the day.
class WeekStrip extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onDay;
  const WeekStrip({super.key, required this.selected, required this.onDay});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final start = startOfWeek(selected);
    final lang = app.settings.lang;
    return Row(children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Builder(builder: (context) {
            final d = addDays(start, i);
            final sel = sameDay(d, selected);
            final isToday = sameDay(d, today());
            final items = calItemsForDay(app, d, prayers: false, work: false);
            final has = items.isNotEmpty;
            return Pressable(
              scale: 0.93,
              onTap: () => onDay(d),
              child: AnimatedContainer(
                duration: Nz.fast,
                curve: Nz.ease,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? c.pillDone : c.panelAlt,
                  borderRadius: BorderRadius.circular(Nz.r3),
                  border: Border.all(color: sel ? c.pillDone : (isToday ? c.accent : c.border)),
                ),
                child: Column(children: [
                  Text(weekdayName(d.weekday, lang, short: true).substring(0, math.min(3, weekdayName(d.weekday, lang, short: true).length)), style: NzText.tiny.copyWith(color: sel ? c.pillDoneText.withValues(alpha: 0.7) : c.textFaint)),
                  const SizedBox(height: 4),
                  Text('${d.day}', style: NzText.number(18).copyWith(color: sel ? c.pillDoneText : c.text)),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: Nz.fast,
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: has ? (sel ? c.accentDeep : c.accent) : Colors.transparent),
                  ),
                ]),
              ),
            );
          }),
        ),
    ]);
  }
}

/// "Free time" gaps as tappable chips (tap = new event at that slot).
class FreeTimeChips extends StatelessWidget {
  final DateTime day;
  const FreeTimeChips({super.key, required this.day});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final slots = freeSlots(app, day);
    final total = slots.fold<int>(0, (a, s) => a + s.$2.difference(s.$1).inMinutes);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.hourglass_empty_rounded, size: 14, color: c.textMuted),
        const SizedBox(width: 6),
        Text(sameDay(day, today()) ? t('calendar.freeToday') : t('calendar.free'), style: NzText.smallStrong.copyWith(color: c.text)),
        const Spacer(),
        Text(slots.isEmpty ? t('calendar.noFree') : fmtDuration(Duration(minutes: total)), style: NzText.smallStrong.copyWith(color: slots.isEmpty ? c.textFaint : c.accent)),
      ]),
      if (slots.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in slots)
            Pressable(
              onTap: () => showEventEditor(context, start: s.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('${hm(s.$1)}–${hm(s.$2)}', style: NzText.smallStrong.copyWith(color: c.text)),
                  const SizedBox(width: 6),
                  Text(fmtDuration(s.$2.difference(s.$1)), style: NzText.tiny.copyWith(color: c.textMuted)),
                ]),
              ),
            ),
        ]),
      ],
    ]);
  }
}

/// Agenda list for one day (used by the week tab on phones and the day side panel on desktop).
class DayAgenda extends StatelessWidget {
  final DateTime day;
  final bool showSleep;
  final bool header;
  const DayAgenda({super.key, required this.day, this.showSleep = false, this.header = true});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final items = calItemsForDay(app, day, sleep: showSleep, prayers: false);
    final lang = app.settings.lang;
    final isToday = sameDay(day, today());
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (header)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Text(longDate(day, lang), style: NzText.h3.copyWith(color: isToday ? c.accent : c.text)),
            const Spacer(),
            Text(relativeDay(day, lang), style: NzText.tiny.copyWith(color: c.textFaint)),
          ]),
        ),
      if (items.isEmpty)
        Text(t('calendar.nothing'), style: NzText.small.copyWith(color: c.textFaint))
      else
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Pressable(
              onTap: it.ref is CalEvent ? () => showEventEditor(context, event: it.ref as CalEvent) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
                child: Row(children: [
                  Container(width: 3, height: 28, decoration: BoxDecoration(color: calColor(c, it), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 74,
                    child: Text(it.allDay ? t('calendar.allDay') : (it.kind == CalKind.task ? hm(it.start) : '${hm(it.start)}–${hm(it.end)}'), style: NzText.tiny.copyWith(color: c.textMuted, fontSize: 10.5)),
                  ),
                  Expanded(child: Text(it.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: it.done ? c.textFaint : c.text, decoration: it.done ? TextDecoration.lineThrough : null))),
                  Text(t('calendar.kind.${it.kind.name}'), style: NzText.tiny.copyWith(color: c.textFaint)),
                ]),
              ),
            ),
          ),
    ]);
  }
}

/// Legend of layers drawn on the calendar.
class CalLegend extends StatelessWidget {
  const CalLegend({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget dot(Color col, String l) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(l, style: NzText.tiny.copyWith(color: c.textMuted)),
        ]);
    return Wrap(spacing: 14, runSpacing: 6, children: [
      dot(c.accent, t('calendar.kind.prayer')),
      dot(c.info, t('calendar.kind.task')),
      dot(c.accent, t('calendar.kind.workout')),
      dot(c.textMuted, t('common.work')),
    ]);
  }
}
