import '../../../ui/kit/kit.dart';
import '../overview_logic.dart';
import 'overview_common.dart';

// ───────────────────────── Where life stands ─────────────────────────

class _StandRow {
  final IconData icon;
  final String label;
  final int big;
  final String sub;
  final List<PillSeg> segs;
  final Section section;
  const _StandRow(this.icon, this.label, this.big, this.sub, this.segs, this.section);
}

List<_StandRow> _standRows(AppState app) {
  final day = today();
  // tasks today
  final tt = tasksForDay(app.tasks.all, day);
  final tDone = tt.where((x) => x.isDoneOn(day)).length;
  final tMoving = tt.where((x) => !x.isDoneOn(day) && !x.isRecurring && (x.status == TaskStatus.doing || x.status == TaskStatus.review)).length;
  // projects
  final ps = app.projects.all.where((p) => !p.archived).toList();
  final pDone = ps.where((p) => p.status == ProjectStatus.done).length;
  final pActive = ps.where((p) => p.status == ProjectStatus.active || p.status == ProjectStatus.review).length;
  // habits
  final (hDone, hPart, hRest) = habitsTodaySplit(app.habits.all);
  // prayers
  final (pOn, pLate, pMiss) = prayerWeek(app.prayerDay);
  // training
  final wk = workoutsThisWeek(app.workouts.all).length;
  const target = 4;
  return [
    _StandRow(Icons.check_circle_outline_rounded, t('nav.tasks'), tt.length, t('overview.nDone', {'n': tDone}),
        [PillSeg(tDone.toDouble(), PillTone.done), PillSeg(tMoving.toDouble(), PillTone.moving), PillSeg((tt.length - tDone - tMoving).toDouble(), PillTone.waiting)], Section.tasks),
    _StandRow(Icons.folder_open_rounded, t('nav.projects'), ps.length, t('overview.nDone', {'n': pDone}),
        [PillSeg(pDone.toDouble(), PillTone.done), PillSeg(pActive.toDouble(), PillTone.moving), PillSeg((ps.length - pDone - pActive).toDouble(), PillTone.waiting)], Section.projects),
    _StandRow(Icons.local_fire_department_rounded, t('nav.habits'), hDone + hPart + hRest, t('overview.nDone', {'n': hDone}),
        [PillSeg(hDone.toDouble(), PillTone.done), PillSeg(hPart.toDouble(), PillTone.moving), PillSeg(hRest.toDouble(), PillTone.waiting)], Section.habits),
    _StandRow(Icons.mosque_outlined, t('nav.prayer'), pOn + pLate, t('overview.nOnTime', {'n': pOn}),
        [PillSeg(pOn.toDouble(), PillTone.done), PillSeg(pLate.toDouble(), PillTone.moving), PillSeg(pMiss.toDouble(), PillTone.waiting)], Section.prayer),
    _StandRow(Icons.fitness_center_rounded, t('nav.training'), wk, t('overview.ofTarget', {'n': target}),
        [PillSeg(wk.toDouble(), PillTone.done), PillSeg((target - wk).clamp(0, target).toDouble(), PillTone.waiting)], Section.training),
  ];
}

class StandsPanel extends StatelessWidget {
  const StandsPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final rows = _standRows(context.app);
    Widget legend(String label, Color col) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: NzText.tiny.copyWith(color: c.textMuted)),
        ]);
    return Panel(
      title: t('overview.stands'),
      subtitle: t('overview.standsSub'),
      trailing: Wrap(spacing: 12, children: [
        legend(t('overview.legendDone'), c.pillDone),
        legend(t('overview.legendMoving'), c.bronze),
        legend(t('overview.legendWaiting'), c.pillIdle),
      ]),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++)
          FadeIn(
            index: i + 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: c.panelAlt, shape: BoxShape.circle, border: Border.all(color: c.border)),
                  child: Icon(rows[i].icon, size: 16, color: c.textMuted),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 78,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(rows[i].label, style: NzText.small.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      AnimatedNumber(value: rows[i].big.toDouble(), format: (v) => v.round().toString(), style: NzText.number(24).copyWith(color: c.text)),
                    ]),
                    Text(rows[i].sub, style: NzText.tiny.copyWith(color: c.textFaint)),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(child: PillBar(segments: rows[i].segs, height: 30)),
                const SizedBox(width: 12),
                RoundArrow(onTap: () => Nav.goTo(context, rows[i].section)),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ───────────────────────── Hero (budget) ─────────────────────────

class BudgetHero extends StatelessWidget {
  final bool compact;
  const BudgetHero({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final (from, to) = app.currentBudgetPeriod;
    final spent = sumTxns(app.txns.all, TxnType.expense, from, to);
    final income = sumTxns(app.txns.all, TxnType.income, from, to);
    final left = app.settings.monthlyBudget - spent;
    final cur = app.settings.currency;
    final byCat = spendByCategory(app.txns.all, from, to);
    var over = 0;
    for (final cat in app.categories.all) {
      if (cat.monthlyLimit > 0 && (byCat[cat.id] ?? 0) > cat.monthlyLimit) over++;
    }
    const ink = Colors.black;
    final inkMuted = Colors.black.withValues(alpha: 0.6);
    Widget tile(String label, double v) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(Nz.r2)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: NzText.tiny.copyWith(color: inkMuted)),
              const SizedBox(height: 4),
              AnimatedNumber(value: v, format: (x) => money(x, currency: cur), style: NzText.number(16).copyWith(color: ink)),
            ]),
          ),
        );
    return Pressable(
      onTap: () => Nav.goTo(context, Section.budget),
      scale: 0.98,
      child: Container(
        padding: EdgeInsets.all(compact ? Nz.s4 : Nz.s5),
        decoration: BoxDecoration(gradient: NzColors.of(context).accentGradient, borderRadius: BorderRadius.circular(Nz.r4)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(Icons.account_balance_wallet_outlined, size: 15, color: inkMuted),
            const SizedBox(width: 6),
            Expanded(child: Text(t('overview.leftMonth'), style: NzText.smallStrong.copyWith(color: inkMuted))),
            const RoundArrow(onTap: _noop, dark: true),
          ]),
          const SizedBox(height: 10),
          AnimatedNumber(value: left, format: (x) => money(x, currency: cur), style: NzText.number(compact ? 30 : 36).copyWith(color: ink)),
          const SizedBox(height: 14),
          Row(children: [tile(t('overview.spent'), spent), const SizedBox(width: 10), tile(t('overview.income'), income)]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(over > 0 ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Text(over == 0 ? t('overview.onTrack') : (over == 1 ? t('overview.overLimit1') : t('overview.overLimitN', {'n': over})),
                  style: NzText.tiny.copyWith(color: Colors.white)),
            ]),
          ),
        ]),
      ),
    );
  }
}

void _noop() {}

// ───────────────────────── Task status donut ─────────────────────────

class TaskStatusCard extends StatelessWidget {
  const TaskStatusCard({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final cnt = taskStatusCounts(context.app.tasks.all);
    final total = cnt.fold<int>(0, (a, b) => a + b);
    final pct = total == 0 ? 0.0 : cnt[3] / total;
    final cols = [c.pillIdle.withValues(alpha: 1), c.bronze, c.accent, c.pillDone];
    final labels = [t('overview.upNext'), t('overview.inProgress'), t('overview.inReview'), t('overview.done')];
    return Panel(
      title: t('overview.taskStatus'),
      subtitle: t('overview.taskCount', {'n': total}),
      trailing: Pressable(
        onTap: () => Nav.goTo(context, Section.tasks),
        child: Text(t('overview.board'), style: NzText.smallStrong.copyWith(color: c.accent)),
      ),
      child: Row(children: [
        Donut(
          size: 112,
          stroke: 12,
          parts: [for (var i = 0; i < 4; i++) (cnt[i].toDouble(), i == 0 ? c.textFaint : cols[i])],
          center: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedNumber(value: pct * 100, format: (v) => '${v.round()}%', style: NzText.number(22).copyWith(color: c.text)),
            Text(t('overview.done').toLowerCase(), style: NzText.tiny.copyWith(color: c.textMuted)),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (var i = 0; i < 4; i++) LegendRow(color: i == 0 ? c.textFaint : cols[i], label: labels[i], count: cnt[i]),
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────── Life pulse ─────────────────────────

class LifePulseCard extends StatefulWidget {
  const LifePulseCard({super.key});
  @override
  State<LifePulseCard> createState() => _LifePulseCardState();
}

class _LifePulseCardState extends State<LifePulseCard> {
  int _range = 0;
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final p = computeLifePulse(_range,
        lang: app.settings.lang, habits: app.habits.all.where((h) => !h.archived).toList(), tasks: app.tasks.all, prayerDay: app.prayerDay);
    final d = p.delta.round();
    return Panel(
      title: t('overview.pulse'),
      subtitle: t('overview.pulseSub'),
      trailing: SlidingTabs(
        tabs: [t('overview.d7'), t('overview.w4'), t('overview.m6')],
        index: _range,
        onChanged: (i) => setState(() => _range = i),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: p.avg, format: (v) => v.round().toString(), style: NzText.number(32).copyWith(color: c.text)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(t('overview.avgWord'), style: NzText.small.copyWith(color: c.textMuted))),
          const Spacer(),
          StatusChip(
            label: t('overview.vsLast', {'d': d >= 0 ? '+$d' : '$d'}),
            color: d >= 0 ? c.success : c.danger,
            icon: d >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          ),
        ]),
        const SizedBox(height: 10),
        LineChart(values: p.values, labels: p.labels, height: 150, target: 80, fmt: (v) => v.round().toString()),
      ]),
    );
  }
}

// ───────────────────────── Up next ─────────────────────────

class UpNextCard extends StatelessWidget {
  final int max;
  const UpNextCard({super.key, this.max = 6});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final tasks = tasksForDay(context.app.tasks.all, today());
    final shown = tasks.take(max).toList();
    return Panel(
      title: t('overview.upNextFor'),
      subtitle: t('overview.upNextSub'),
      trailing: Pressable(
        onTap: () => Nav.goTo(context, Section.tasks),
        child: Text(t('common.all'), style: NzText.smallStrong.copyWith(color: c.accent)),
      ),
      child: shown.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(child: Text(t('overview.nothingToday'), style: NzText.small.copyWith(color: c.textMuted))),
            )
          : Column(children: [for (final x in shown) TaskRow(key: ValueKey(x.id), task: x)]),
    );
  }
}

// ───────────────────────── Small cards ─────────────────────────

class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({super.key});
  @override
  Widget build(BuildContext context) => Panel(
        onTap: () => Nav.goTo(context, Section.prayer),
        child: const NextPrayerBody(),
      );
}

class HabitsTodayCard extends StatelessWidget {
  const HabitsTodayCard({super.key});
  @override
  Widget build(BuildContext context) {
    final (d, p, r) = habitsTodaySplit(context.app.habits.all);
    return Panel(
      title: t('overview.habitsToday'),
      subtitle: t('overview.nOfN', {'a': d, 'b': d + p + r}),
      trailing: RoundArrow(onTap: () => Nav.goTo(context, Section.habits)),
      child: const HabitChips(),
    );
  }
}

class XpCard extends StatelessWidget {
  const XpCard({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    if (!app.settings.showXp) return const SizedBox.shrink();
    final xp = app.xp;
    return Panel(
      child: Row(children: [
        ProgressRing(
          value: xp.progress,
          size: 64,
          stroke: 6,
          center: Text('${xp.level}', style: NzText.number(22).copyWith(color: c.text)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('common.level', {'n': xp.level}), style: NzText.h3.copyWith(color: c.text)),
            const SizedBox(height: 2),
            Text('${xp.intoLevel} / ${xp.levelSize} XP', style: NzText.small.copyWith(color: c.textMuted)),
            const SizedBox(height: 8),
            ProgressLine(value: xp.progress, height: 5),
          ]),
        ),
      ]),
    );
  }
}

class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final (w, l) = balanceWeek(app.tasks.all, app.events.all);
    String h(double m) => '${(m / 60).toStringAsFixed(m >= 600 ? 0 : 1)}${t('common.h')}';
    return Panel(
      title: t('overview.balance'),
      subtitle: t('overview.balanceSub'),
      trailing: RoundArrow(onTap: () => Nav.goTo(context, Section.calendar)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PillBar(height: 28, segments: [PillSeg(w, PillTone.done, label: h(w)), PillSeg(l, PillTone.moving, label: h(l))]),
        const SizedBox(height: 10),
        Row(children: [
          _dot(c, c.pillDone, t('common.work')),
          const SizedBox(width: 16),
          _dot(c, c.bronze, t('common.life')),
        ]),
      ]),
    );
  }

  Widget _dot(NzColors c, Color col, String label) => Row(children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: NzText.tiny.copyWith(color: c.textMuted)),
      ]);
}

class TrainingWeekCard extends StatelessWidget {
  final double height;
  const TrainingWeekCard({super.key, this.height = 90});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final mins = trainingMinutesWeek(app.workouts.all);
    final n = workoutsThisWeek(app.workouts.all).length;
    final lang = app.settings.lang;
    return Panel(
      onTap: () => Nav.goTo(context, Section.training),
      title: t('overview.trainingWeek'),
      subtitle: t('overview.sessions', {'n': n}),
      trailing: Text(fmtDuration(Duration(minutes: mins.fold<double>(0, (a, b) => a + b).round())), style: NzText.number(16).copyWith(color: c.text)),
      child: BarChart(
        values: mins,
        height: height,
        highlight: today().weekday - 1,
        labels: [for (var i = 1; i <= 7; i++) weekdayName(i, lang, short: true).substring(0, 1)],
        valueLabel: (v) => '${v.round()} ${t('common.min')}',
      ),
    );
  }
}

class SleepCard extends StatelessWidget {
  final bool toggle;
  const SleepCard({super.key, this.toggle = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final open = app.openSleep;
    final last = lastSleep(app.sleep.all);
    final target = app.settings.sleepTargetMin;
    final mins = last?.duration.inMinutes ?? 0;
    return Panel(
      onTap: toggle ? null : () => Nav.goTo(context, Section.sleep),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(open != null ? Icons.bedtime_rounded : Icons.bedtime_outlined, size: 16, color: c.textMuted),
          const SizedBox(width: 6),
          Expanded(child: Text(open != null ? t('overview.sleepingSince', {'t': hm(open.bed)}) : t('overview.sleepLast'), style: NzText.smallStrong.copyWith(color: c.textMuted))),
          if (toggle) RoundArrow(onTap: () => Nav.goTo(context, Section.sleep)),
        ]),
        const SizedBox(height: 10),
        if (open == null)
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Text(last == null ? '–' : fmtDuration(Duration(minutes: mins)), style: NzText.number(26).copyWith(color: c.text)),
            const SizedBox(width: 14),
            Expanded(child: ProgressLine(value: target == 0 ? 0 : mins / target, height: 6)),
            const SizedBox(width: 8),
            Text(fmtDuration(Duration(minutes: target)), style: NzText.tiny.copyWith(color: c.textFaint)),
          ])
        else
          Tick(builder: (_, now) => Text(clock(now.difference(open.bed)), style: NzText.number(26).copyWith(color: c.text))),
        if (toggle) ...[
          const SizedBox(height: 14),
          NzButton(
            label: open != null ? t('quick.wake') : t('quick.sleep'),
            icon: open != null ? Icons.wb_sunny_outlined : Icons.bedtime_outlined,
            kind: open != null ? BtnKind.primary : BtnKind.solid,
            expand: true,
            onTap: () => open != null ? app.wakeUp() : app.goToBed(),
          ),
        ],
      ]),
    );
  }
}
