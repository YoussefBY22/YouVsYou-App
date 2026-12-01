import '../../ui/kit/kit.dart';
import 'rival_metrics.dart';
import 'rival_widgets.dart';

const _basePlaces = ['mosque', 'home', 'work', 'other'];

/// Tab 3 — go back to any date and see (and fix) what you did.
class HistoryTab extends StatelessWidget {
  final bool wide;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  const HistoryTab({super.key, required this.wide, required this.day, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final d = duel(app, day);
    final left = <Widget>[
      _Summary(day: day, duelDay: d),
      _PrayersPanel(day: day),
      _DayLogPanel(key: ValueKey(dayKey(day)), day: day, duelDay: d),
    ];
    final right = <Widget>[
      if (wide) MonthGrid(day: day, onDay: onDay),
      _HabitsPanel(day: day),
      _TasksPanel(day: day),
      _MoneyPanel(day: day),
      _TrainingSleepPanel(day: day),
    ];
    Widget stack(List<Widget> l, int off) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < l.length; i++) FadeIn(index: i + off, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: l[i])),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FadeIn(child: DayNav(day: day, onChanged: onDay)),
      const SizedBox(height: 12),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: stack(left, 1)),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: stack(right, 1)),
        ])
      else ...[
        FadeIn(index: 1, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: MonthGrid(day: day, onDay: onDay))),
        stack([...left, ...right.skip(1)], 2),
      ],
    ]);
  }
}

// ───────────────────────── month grid ─────────────────────────

class MonthGrid extends StatelessWidget {
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  const MonthGrid({super.key, required this.day, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final first = startOfMonth(day);
    final n = daysInMonth(day);
    final lead = first.weekday - 1;
    final now = today();
    final lang = app.settings.lang;
    final cells = <Widget>[];
    for (var i = 0; i < lead; i++) {
      cells.add(const SizedBox());
    }
    for (var i = 1; i <= n; i++) {
      final d = DateTime(day.year, day.month, i);
      final future = d.isAfter(now);
      final m = future ? null : duel(app, d).match;
      final sel = sameDay(d, day);
      cells.add(Pressable(
        scale: 0.9,
        onTap: () => onDay(d),
        child: Container(
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: m == null ? c.panelAlt.withValues(alpha: 0.5) : Color.lerp(c.pillIdle, c.pillDone, (m / 100).clamp(0.0, 1.0)),
            borderRadius: BorderRadius.circular(8),
            border: sel ? Border.all(color: c.accent, width: 2) : null,
          ),
          child: Text('$i', style: NzText.tiny.copyWith(color: m != null && m > 55 ? c.pillDoneText : c.textMuted, fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
        ),
      ));
    }
    return Panel(
      title: '${monthName(day.month, lang)} ${day.year}',
      subtitle: t('rival.gridSub'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        NzIconButton(icon: Icons.chevron_left_rounded, size: 30, onTap: () => onDay(DateTime(day.year, day.month - 1, 1))),
        const SizedBox(width: 6),
        NzIconButton(icon: Icons.chevron_right_rounded, size: 30, onTap: () => onDay(DateTime(day.year, day.month + 1, 1))),
      ]),
      child: Column(children: [
        Row(children: [
          for (var w = 1; w <= 7; w++)
            Expanded(child: Center(child: Text(weekdayName(w, lang, short: true).substring(0, 1).toUpperCase(), style: NzText.tiny.copyWith(color: c.textFaint)))),
        ]),
        const SizedBox(height: 4),
        GridView.count(crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.15, children: cells),
      ]),
    );
  }
}

// ───────────────────────── panels ─────────────────────────

class _Summary extends StatelessWidget {
  final DateTime day;
  final DuelDay duelDay;
  const _Summary({required this.day, required this.duelDay});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final life = lifeScoreOf(app, day);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: _Big(label: t('rival.matchLabel'), value: duelDay.match, suffix: '%')),
          Container(width: 1, height: 44, color: c.border),
          const SizedBox(width: 16),
          Expanded(child: _Big(label: t('rival.lifeScore'), value: life, suffix: '')),
        ]),
        const SizedBox(height: 14),
        for (final r in duelDay.rows.where((r) => r.applies))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Icon(r.met ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 16, color: r.met ? c.success : (r.score >= 0.5 ? c.bronze : c.danger)),
              const SizedBox(width: 10),
              Expanded(child: Text(standardTitle(r.standard), style: NzText.body.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text(fmtValue(r.standard, r.actual), style: NzText.smallStrong.copyWith(color: c.text)),
              Text('  ${fmtTarget(r.standard)}', style: NzText.small.copyWith(color: c.textFaint)),
            ]),
          ),
      ]),
    );
  }
}

class _Big extends StatelessWidget {
  final String label, suffix;
  final double value;
  const _Big({required this.label, required this.value, required this.suffix});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Overline(label),
      const SizedBox(height: 6),
      AnimatedNumber(value: value, format: (v) => '${v.round()}$suffix', style: NzText.number(38).copyWith(color: c.text)),
    ]);
  }
}

class _PrayersPanel extends StatelessWidget {
  final DateTime day;
  const _PrayersPanel({required this.day});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final pd = app.prayerDay(day);
    final times = prayerMapFor(app, day);
    final places = [..._basePlaces, ...app.settings.prayerPlaces];
    return Panel(
      title: t('rival.prayers'),
      subtitle: t('rival.prayersSub', {'a': pd.onTimeCount, 'b': pd.mosqueCount}),
      child: Column(children: [
        for (var i = 0; i < Salah.values.length; i++) ...[
          if (i > 0) Divider(height: 22, color: c.border),
          _PrayerRow(day: day, salah: Salah.values[i], time: times[Salah.values[i].name]!, pd: pd, places: places),
        ],
      ]),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  final DateTime day;
  final Salah salah;
  final DateTime time;
  final PrayerDay pd;
  final List<String> places;
  const _PrayerRow({required this.day, required this.salah, required this.time, required this.pd, required this.places});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.appRead;
    final m = pd.mark(salah);
    final shown = m == PrayerMark.jamaah ? PrayerMark.onTime : m;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(t('prayer.${salah.name}'), style: NzText.bodyStrong.copyWith(color: c.text)),
        const SizedBox(width: 8),
        Text(hm(time), style: NzText.small.copyWith(color: c.textFaint)),
        const Spacer(),
        if (m != PrayerMark.none)
          StatusChip(
            label: t('rival.mark.${m.name}'),
            color: m == PrayerMark.onTime || m == PrayerMark.jamaah ? c.success : (m == PrayerMark.missed ? c.danger : c.bronze),
          ),
      ]),
      const SizedBox(height: 8),
      ChoiceRow<PrayerMark>(
        values: const [PrayerMark.onTime, PrayerMark.late, PrayerMark.qada, PrayerMark.missed],
        selected: shown,
        label: (v) => t('rival.mark.${v.name}'),
        onSelect: (v) => app.markPrayer(day, salah, v == shown ? PrayerMark.none : v),
      ),
      const SizedBox(height: 6),
      ChoiceRow<String>(
        values: places,
        selected: pd.places[salah],
        label: placeLabel,
        icon: (p) => p == 'mosque' ? Icons.mosque_rounded : null,
        onSelect: (p) => app.setPrayerPlace(day, salah, p == pd.places[salah] ? null : p),
      ),
    ]);
  }
}

class _DayLogPanel extends StatefulWidget {
  final DateTime day;
  final DuelDay duelDay;
  const _DayLogPanel({super.key, required this.day, required this.duelDay});
  @override
  State<_DayLogPanel> createState() => _DayLogPanelState();
}

class _DayLogPanelState extends State<_DayLogPanel> {
  late final TextEditingController _note;
  late final DateTime _day;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    _day = widget.day;
    _note = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final first = _app == null;
    _app = context.appRead;
    if (first) _note.text = _app!.dayLog(_day).note;
  }

  @override
  void dispose() {
    _saveNote();
    _note.dispose();
    super.dispose();
  }

  void _saveNote() {
    final app = _app;
    if (app == null) return;
    final l = app.dayLog(_day);
    if (l.note == _note.text) return;
    l.note = _note.text;
    app.daylogs.save(l);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final manual = widget.duelDay.rows.where((r) => isManualMetric(r.standard.metric) || r.standard.metric == 'wake_time' || r.standard.metric == 'sleep_min').toList();
    return Panel(
      title: t('rival.dayLog'),
      subtitle: t('rival.dayLogSub'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final r in manual)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(NzIcons.of(r.standard.icon), size: 16, color: c.textMuted),
                const SizedBox(width: 8),
                Expanded(child: Text(standardTitle(r.standard), style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text(fmtValue(r.standard, r.actual), style: NzText.number(18).copyWith(color: c.text)),
              ]),
              const SizedBox(height: 6),
              MetricInput(standard: r.standard, day: widget.day, value: r.actual),
            ]),
          ),
        Focus(
          onFocusChange: (f) {
            if (!f) _saveNote();
          },
          child: NzField(controller: _note, hint: t('rival.notePlaceholder'), maxLines: 3, onSubmit: (_) => _saveNote()),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final Widget lead;
  final String title;
  final String? trailing;
  const _Row({required this.lead, required this.title, this.trailing});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        lead,
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: NzText.body.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (trailing != null) Text(trailing!, style: NzText.smallStrong.copyWith(color: c.textMuted)),
      ]),
    );
  }
}

Widget _empty(BuildContext context, String text) => Text(text, style: NzText.small.copyWith(color: NzColors.of(context).textFaint));

class _HabitsPanel extends StatelessWidget {
  final DateTime day;
  const _HabitsPanel({required this.day});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final list = app.habits.all.where((h) => !h.archived && h.isDueOn(day)).toList();
    final (done, due) = habitsDay(app.habits.all, day);
    return Panel(
      title: t('rival.habits'),
      subtitle: '$done/$due',
      child: list.isEmpty
          ? _empty(context, t('rival.nothing'))
          : Column(children: [
              for (final h in list)
                _Row(
                  lead: Icon(h.doneOn(day) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: h.doneOn(day) ? c.success : c.textFaint),
                  title: h.name,
                  trailing: h.target > 1 ? '${h.countOn(day)}/${h.target}' : null,
                ),
            ]),
    );
  }
}

class _TasksPanel extends StatelessWidget {
  final DateTime day;
  const _TasksPanel({required this.day});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final list = tasksForDay(app.tasks.all, day);
    final done = list.where((t) => t.isDoneOn(day)).length;
    return Panel(
      title: t('rival.tasks'),
      subtitle: '$done/${list.length}',
      child: list.isEmpty
          ? _empty(context, t('rival.nothing'))
          : Column(children: [
              for (final k in list.take(12))
                _Row(
                  lead: Icon(k.isDoneOn(day) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: k.isDoneOn(day) ? c.success : c.textFaint),
                  title: k.title,
                  trailing: k.hasTime && k.due != null ? hm(k.due!) : null,
                ),
            ]),
    );
  }
}

class _MoneyPanel extends StatelessWidget {
  final DateTime day;
  const _MoneyPanel({required this.day});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final by = spendByCategory(app.txns.all, day, day);
    final total = by.values.fold<double>(0, (a, b) => a + b);
    final cur = app.settings.currency;
    final entries = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Panel(
      title: t('rival.money'),
      subtitle: t('rival.allowance', {'v': money(allowancePerDay(app, day), currency: cur)}),
      trailing: Text(money(total, currency: cur), style: NzText.number(20).copyWith(color: c.text)),
      child: entries.isEmpty
          ? _empty(context, t('rival.noSpend'))
          : Column(children: [
              for (final e in entries)
                Builder(builder: (_) {
                  final cat = app.categoryOf(e.key);
                  return _Row(
                    lead: IconTile(iconKey: cat?.icon ?? 'other', color: paletteColor(cat?.color ?? 9), size: 28),
                    title: cat?.name ?? '—',
                    trailing: money(e.value, currency: cur),
                  );
                }),
            ]),
    );
  }
}

class _TrainingSleepPanel extends StatelessWidget {
  final DateTime day;
  const _TrainingSleepPanel({required this.day});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final wk = workoutsOn(app, day);
    final sl = sleepOn(app, day);
    return Panel(
      title: t('rival.trainingSleep'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (wk.isEmpty && sl.isEmpty) _empty(context, t('rival.nothing')),
        for (final w in wk)
          _Row(
            lead: Icon(Icons.fitness_center_rounded, size: 18, color: c.textMuted),
            title: app.workoutTypes.byId(w.typeId)?.name ?? t('rival.training'),
            trailing: '${hm(w.start)} · ${fmtMin(w.activeTime.inMinutes)}',
          ),
        for (final l in sl)
          _Row(
            lead: Icon(Icons.bedtime_outlined, size: 18, color: c.textMuted),
            title: t('rival.sleep'),
            trailing: '${hm(l.bed)} → ${hm(l.wake!)} · ${fmtMin(l.duration.inMinutes)}',
          ),
      ]),
    );
  }
}
