import 'dart:async';

import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';
import '../tutorial/tutorial_target.dart';
import 'place_chips.dart';
import 'prayer_logic.dart';

/// Round mark toggle (on time / jamaah / late / missed / qada).
class MarkButton extends StatelessWidget {
  final PrayerMark mark;
  final bool selected;
  final bool enabled;
  final double size;
  final VoidCallback onTap;
  const MarkButton({super.key, required this.mark, required this.selected, required this.enabled, required this.onTap, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = markColor(c, mark);
    return Tooltip(
      message: markLabel(mark),
      child: Pressable(
        onTap: enabled ? onTap : null,
        scale: 0.88,
        child: AnimatedOpacity(
          duration: Nz.fast,
          opacity: enabled ? 1 : 0.3,
          child: AnimatedContainer(
            duration: Nz.fast,
            curve: Nz.ease,
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? col : c.panelAlt,
              border: Border.all(color: selected ? col : c.border),
              boxShadow: selected ? [BoxShadow(color: col.withValues(alpha: 0.35), blurRadius: 12)] : null,
            ),
            child: Icon(markIcon(mark), size: size * 0.5, color: selected ? const Color(0xFF111112) : c.textMuted),
          ),
        ),
      ),
    );
  }
}

/// Row of the five mark toggles for one prayer of one day. Tapping the active one clears it.
class MarkRow extends StatelessWidget {
  final DateTime day;
  final Salah salah;
  final bool enabled;
  final bool labels;
  final double size;
  const MarkRow({super.key, required this.day, required this.salah, required this.enabled, this.labels = false, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final cur = app.prayerDay(day).mark(salah);
    return Row(
      mainAxisSize: labels ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final m in markChoices)
          Padding(
            padding: EdgeInsets.only(left: labels ? 0 : 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              MarkButton(
                mark: m,
                size: size,
                enabled: enabled,
                selected: cur == m,
                onTap: () {
                  app.markPrayer(day, salah, cur == m ? PrayerMark.none : m);
                  app.platform.haptic();
                },
              ),
              if (labels) ...[
                const SizedBox(height: 4),
                Text(markLabel(m), style: NzText.tiny.copyWith(color: cur == m ? c.text : c.textFaint, fontSize: 10)),
              ],
            ]),
          ),
      ],
    );
  }
}

/// Today's six rows (Sunrise is info only).
class PrayerTodayList extends StatefulWidget {
  const PrayerTodayList({super.key});
  @override
  State<PrayerTodayList> createState() => _PrayerTodayListState();
}

class _PrayerTodayListState extends State<PrayerTodayList> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final now = DateTime.now();
    final day = today();
    final calc = app.prayerCalc;
    final times = calc.compute(day);
    final tomorrow = calc.compute(addDays(day, 1));
    final cur = calc.current(now);

    final rows = <Widget>[];
    var i = 0;
    for (final slot in PrayerSlot.values) {
      final idx = i++;
      if (slot == PrayerSlot.sunrise) {
        rows.add(FadeIn(index: idx, offset: 8, child: _SunriseRow(time: times[slot], passed: !times[slot].isAfter(now))));
        continue;
      }
      final salah = Salah.values.firstWhere((s) => s.name == slot.name);
      final started = !times[slot].isAfter(now);
      final ended = !times.windowEnd(slot, tomorrow).isAfter(now);
      final pd = app.prayerDay(day);
      final mark = pd.mark(salah);
      // the tutorial points at one prayer (the current one, else Fajr), not the whole list
      final pointed = (cur != null && cur != PrayerSlot.sunrise) ? cur.name == slot.name : salah == Salah.fajr;
      rows.add(FadeIn(
        index: idx,
        offset: 8,
        child: TutorialTarget(id: pointed ? 'prayer.row' : 'prayer.row.$idx', child: _PrayerRow(
          day: day,
          salah: salah,
          time: times[slot],
          started: started,
          ended: ended,
          isCurrent: cur == slot && started,
          mark: mark,
          prayedAt: pd.times[salah],
          color: c,
        )),
      ));
    }
    return Column(children: [
      for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 8), child: r),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(t('prayer.tapAgain'), style: NzText.tiny.copyWith(color: c.textFaint)),
      ),
    ]);
  }
}

class _SunriseRow extends StatelessWidget {
  final DateTime time;
  final bool passed;
  const _SunriseRow({required this.time, required this.passed});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
      child: Row(children: [
        Icon(Icons.wb_twilight_rounded, size: 18, color: c.textFaint),
        const SizedBox(width: 12),
        Expanded(child: Text(t('prayer.sunrise'), style: NzText.bodyStrong.copyWith(color: c.textMuted))),
        Text(t('prayer.infoOnly'), style: NzText.tiny.copyWith(color: c.textFaint)),
        const SizedBox(width: 12),
        Text(hm(time), style: NzText.number(16, w: FontWeight.w500).copyWith(color: passed ? c.textFaint : c.textMuted)),
      ]),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  final DateTime day;
  final Salah salah;
  final DateTime time;
  final bool started, ended, isCurrent;
  final PrayerMark mark;
  final String? prayedAt;
  final NzColors color;
  const _PrayerRow({required this.day, required this.salah, required this.time, required this.started, required this.ended, required this.isCurrent, required this.mark, required this.color, this.prayedAt});

  @override
  Widget build(BuildContext context) {
    final c = color;
    final unmarkedPassed = started && ended && mark == PrayerMark.none;
    final border = isCurrent && mark == PrayerMark.none
        ? c.accent.withValues(alpha: 0.7)
        : unmarkedPassed
            ? c.accent.withValues(alpha: 0.35)
            : c.border;
    final bg = unmarkedPassed ? c.accent.withValues(alpha: 0.05) : c.panelAlt;
    final status = mark != PrayerMark.none
        ? markLabel(mark)
        : !started
            ? t('prayer.upcoming')
            : isCurrent
                ? t('prayer.now')
                : t('prayer.notMarked');
    final statusColor = mark != PrayerMark.none ? markColor(c, mark) : (unmarkedPassed || isCurrent ? c.accent : c.textFaint);

    return AnimatedContainer(
      duration: Nz.med,
      curve: Nz.ease,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: border)),
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 520;
        final head = Row(children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(salahLabel(salah, day), style: NzText.h3.copyWith(color: started ? c.text : c.textMuted)),
              const SizedBox(height: 2),
              Row(children: [
                Text(status, style: NzText.tiny.copyWith(color: statusColor)),
                if (mark != PrayerMark.none && mark != PrayerMark.missed)
                  Pressable(
                    onTap: () async {
                      final p = (prayedAt ?? hm(DateTime.now())).split(':');
                      final x = await pickTime(context, initial: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
                      if (x != null && context.mounted) context.appRead.setPrayerTime(day, salah, '${two(x.hour)}:${two(x.minute)}');
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(prayedAt == null ? '· ${t('prayer.setTime')}' : '· ${t('prayer.prayedAt', {'t': prayedAt!})}',
                          style: NzText.tiny.copyWith(color: c.textMuted, decoration: TextDecoration.underline, decorationColor: c.textFaint)),
                    ),
                  ),
              ]),
            ]),
          ),
          Text(hm(time), style: NzText.number(22).copyWith(color: started ? c.text : c.textMuted)),
        ]);
        final chips = Align(alignment: Alignment.centerLeft, child: PlaceChips(day: day, salah: salah, enabled: started));
        if (wide) {
          return Column(children: [
            Row(children: [
              Expanded(child: head),
              const SizedBox(width: 20),
              MarkRow(day: day, salah: salah, enabled: started),
            ]),
            const SizedBox(height: 10),
            chips,
          ]);
        }
        return Column(children: [
          head,
          const SizedBox(height: 12),
          MarkRow(day: day, salah: salah, enabled: started, labels: true, size: 42),
          const SizedBox(height: 10),
          chips,
        ]);
      }),
    );
  }
}

/// Bottom sheet to correct the marks of any past day.
Future<void> showDayMarks(BuildContext context, DateTime day) {
  return showNzSheet(
    context,
    title: longDate(day, I18n.lang),
    builder: (ctx) {
      final app = ctx.app;
      final c = NzColors.of(ctx);
      final times = app.prayerCalc.compute(day);
      final now = DateTime.now();
      return Column(children: [
        for (final s in Salah.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                SizedBox(width: 72, child: Text(salahLabel(s, day), style: NzText.bodyStrong.copyWith(color: c.text))),
                Expanded(child: MarkRow(day: day, salah: s, enabled: !times[slotOf(s)].isAfter(now), size: 34, labels: false)),
              ]),
              const SizedBox(height: 8),
              PlaceChips(day: day, salah: s, enabled: !times[slotOf(s)].isAfter(now)),
            ]),
          ),
      ]);
    },
  );
}
