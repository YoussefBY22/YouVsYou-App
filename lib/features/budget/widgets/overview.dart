import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import '../txn_editor.dart';
import 'charts.dart';
import 'common.dart';
import 'range.dart';
import 'transactions.dart' show TxnRow;

/// Overview tab. Follows the chosen range (day, budget month, year, everything).
class OverviewTab extends StatelessWidget {
  final bool wide;
  const OverviewTab({super.key, required this.wide});

  @override
  Widget build(BuildContext context) => RangeListener(builder: (context, range) => _body(context, range));

  Widget _body(BuildContext context, BudgetRange range) {
    final app = context.app;
    final s = app.settings;
    final now = DateTime.now();
    final period = resolveRange(app, range);
    final txns = app.txns.all;
    final sum = summarize(txns, period.$1, period.$2);
    final month = range.kind == RangeKind.month;
    final elapsed = daysElapsed(period, now);
    final total = periodLength(period);
    final left = s.monthlyBudget - sum.expenses;
    final daysLeft = daysRemaining(period, now);
    final projected = projectedSpend(sum.expenses, elapsed, total);
    final status = budgetStatus(budget: s.monthlyBudget, spent: sum.expenses, projected: projected);

    final picker = FadeIn(child: Panel(padding: const EdgeInsets.all(Nz.s3), child: const RangeBar()));
    final hero = FadeIn(
      index: 1,
      child: month
          ? HeroCard(
              period: period,
              budget: s.monthlyBudget,
              spent: sum.expenses,
              income: sum.income,
              left: left,
              safe: safePerDay(left, daysLeft),
              daysLeft: daysLeft,
              status: status,
              projected: projected,
            )
          : RangeHero(sum: sum, count: txns.where((x) => range.containsDay(x.date, s.monthStartDay) || (range.kind == RangeKind.all)).length),
    );
    final todayStrip = FadeIn(index: 2, child: TodayStrip(txns: txns));
    final Widget trend = switch (range.kind) {
      RangeKind.month => DailyPanel(period: period, txns: txns, budget: s.monthlyBudget, avg: avgPerDay(sum.expenses, elapsed)),
      RangeKind.day => DayListPanel(day: period.$1, txns: txns),
      RangeKind.year => BarsPanel(title: t('budget.byMonth'), periods: monthsOfYear(txns, period.$1.year), labelOf: (p) => monthName(p.from.month, s.lang, short: true)),
      RangeKind.all => BarsPanel(title: t('budget.byYear'), periods: yearsOf(txns), labelOf: (p) => '${p.from.year}'),
    };
    final daily = FadeIn(index: 3, child: trend);
    final cats = FadeIn(index: 4, child: CategoryPanel(period: period, txns: txns));
    final insights = month ? FadeIn(index: 5, child: InsightsPanel(period: period, txns: txns, sum: sum, elapsed: elapsed, total: total, projected: projected)) : null;
    final compare = FadeIn(index: 6, child: ComparePanel(txns: txns, startDay: s.monthStartDay));

    const gap = SizedBox(height: Nz.s3);
    if (!wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        picker,
        gap,
        hero,
        gap,
        if (rangeIsNow(app, range)) ...[todayStrip, gap],
        daily,
        gap,
        cats,
        if (insights != null) ...[gap, insights],
        gap,
        compare,
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [picker, gap, hero, gap, daily, gap, compare])),
      const SizedBox(width: Nz.s4),
      Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [todayStrip, gap, cats, if (insights != null) ...[gap, insights]])),
    ]);
  }
}

/// Summary card for a day, a year or everything (no monthly budget involved).
class RangeHero extends StatelessWidget {
  final PeriodSummary sum;
  final int count;
  const RangeHero({super.key, required this.sum, required this.count});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final balance = sum.income - sum.expenses;
    Widget tile(String l, double v, Color col) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(Nz.s3),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l, style: NzText.small.copyWith(color: c.textMuted)),
              FittedBox(fit: BoxFit.scaleDown, child: Text(fmt(context, v), style: NzText.number(20).copyWith(color: col))),
            ]),
          ),
        );
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Overline(t('budget.balance')),
        const SizedBox(height: 4),
        AnimatedNumber(value: balance, format: (v) => fmt(context, v, sign: true), style: NzText.number(38).copyWith(color: balance < 0 ? c.danger : c.success)),
        Text(t('budget.balanceHint', {'n': count}), style: NzText.small.copyWith(color: c.textMuted)),
        const SizedBox(height: Nz.s3),
        Row(children: [tile(t('budget.spent'), sum.expenses, c.text), const SizedBox(width: 8), tile(t('budget.earned'), sum.income, c.success), const SizedBox(width: 8), tile(t('budget.saved'), sum.saved, c.info)]),
      ]),
    );
  }
}

/// Every transaction of one day.
class DayListPanel extends StatelessWidget {
  final DateTime day;
  final List<Txn> txns;
  const DayListPanel({super.key, required this.day, required this.txns});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final l = txns.where((x) => sameDay(x.date, day)).toList()..sort((a, b) => b.date.compareTo(a.date));
    return Panel(
      title: t('budget.dayTxns'),
      child: l.isEmpty
          ? Padding(padding: const EdgeInsets.all(Nz.s4), child: Text(t('budget.noTxns'), textAlign: TextAlign.center, style: NzText.small.copyWith(color: c.textMuted)))
          : Column(children: [for (final x in l) TxnRow(txn: x)]),
    );
  }
}

/// Spent vs earned per month (year view) or per year (everything).
class BarsPanel extends StatelessWidget {
  final String title;
  final List<PeriodSummary> periods;
  final String Function(PeriodSummary) labelOf;
  const BarsPanel({super.key, required this.title, required this.periods, required this.labelOf});
  @override
  Widget build(BuildContext context) {
    final lang = context.app.settings.lang;
    return Panel(
      title: title,
      child: CompareBars(
        expenses: [for (final p in periods) p.expenses],
        income: [for (final p in periods) p.income],
        labels: [for (final p in periods) labelOf(p)],
        tips: [for (final p in periods) '${shortDate(p.from, lang)} – ${shortDate(p.to, lang)}\n${t('budget.spent')} ${fmt(context, p.expenses)}\n${t('budget.income')} ${fmt(context, p.income)}'],
      ),
    );
  }
}

String periodLabel(BuildContext context, (DateTime, DateTime) p) {
  final lang = context.app.settings.lang;
  return '${shortDate(p.$1, lang)} – ${shortDate(p.$2, lang)}';
}

// ───────────────────────────── Hero ─────────────────────────────

class HeroCard extends StatelessWidget {
  final (DateTime, DateTime) period;
  final double budget, spent, income, left, safe;
  final int daysLeft;
  final BudgetStatus status;
  final double projected;
  const HeroCard({super.key, required this.period, required this.budget, required this.spent, required this.income, required this.left, required this.safe, required this.daysLeft, required this.status, this.projected = 0});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    const ink = Color(0xFF1A1206);
    final inkSoft = ink.withValues(alpha: 0.62);
    final (dot, label) = switch (status) {
      BudgetStatus.onTrack => (c.success, t('budget.status.onTrack')),
      BudgetStatus.watch => (c.accent, t('budget.status.watch')),
      BudgetStatus.over => (c.danger, t('budget.status.over')),
    };
    final usedRatio = budget <= 0 ? 0.0 : spent / budget;
    return Pressable(
      scale: 0.985,
      onTap: () => _detail(context),
      child: Container(
      padding: const EdgeInsets.all(Nz.s5),
      decoration: BoxDecoration(
        gradient: c.accentGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: c.accentDeep.withValues(alpha: c.isDark ? 0.22 : 0.3), blurRadius: 32, offset: const Offset(0, 14))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(t('budget.leftInBudget').toUpperCase(), style: NzText.overline.copyWith(color: inkSoft))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: ink.withValues(alpha: 0.88), borderRadius: BorderRadius.circular(Nz.rPill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(label, style: NzText.tiny.copyWith(color: Colors.white)),
            ]),
          ),
        ]),
        const SizedBox(height: Nz.s2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AnimatedNumber(value: left, format: (v) => fmt(context, v), style: NzText.number(46).copyWith(color: ink)),
        ),
        const SizedBox(height: 4),
        Text(t('budget.leftFormula', {'b': fmt(context, budget), 's': fmt(context, spent)}), style: NzText.smallStrong.copyWith(color: ink.withValues(alpha: 0.75))),
        Text('${periodLabel(context, period)}  ·  ${t('budget.daysLeft', {'n': daysLeft})}', style: NzText.small.copyWith(color: inkSoft)),
        const SizedBox(height: Nz.s4),
        Container(
          height: 6,
          decoration: BoxDecoration(color: ink.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(Nz.rPill)),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: clamp01(usedRatio)),
            duration: Nz.slow,
            curve: Nz.ease,
            builder: (_, v, __) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: Container(decoration: BoxDecoration(color: ink.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(Nz.rPill))),
            ),
          ),
        ),
        const SizedBox(height: Nz.s4),
        Row(children: [
          Expanded(child: _HeroTile(label: t('budget.spent'), value: fmt(context, spent), sub: budget > 0 ? t('budget.pctOfBudget', {'p': pct(usedRatio)}) : '')),
          const SizedBox(width: Nz.s2),
          Expanded(child: _HeroTile(label: t('budget.income'), value: fmt(context, income), sub: t('budget.thisPeriod'))),
        ]),
        const SizedBox(height: Nz.s2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: ink.withValues(alpha: 0.88), borderRadius: BorderRadius.circular(Nz.r3)),
          child: Row(children: [
            Icon(Icons.bolt_rounded, size: 18, color: c.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(t('budget.safeToday'), style: NzText.smallStrong.copyWith(color: Colors.white70))),
            AnimatedNumber(value: safe, format: (v) => fmt(context, v), style: NzText.number(20).copyWith(color: Colors.white)),
          ]),
        ),
      ]),
    ),
    );
  }

  void _detail(BuildContext context) {
    showDetail<void>(context, title: t('budget.leftInBudget'), subtitle: periodLabel(context, period), builder: (ctx) {
      final c = NzColors.of(ctx);
      Widget line(String l, String v, {Color? color, bool bold = false}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(child: Text(l, style: (bold ? NzText.bodyStrong : NzText.body).copyWith(color: c.text))),
              Text(v, style: NzText.number(16).copyWith(color: color ?? c.text)),
            ]),
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        line(t('budget.monthlyBudget'), fmt(ctx, budget)),
        line(t('budget.spent'), fmt(ctx, -spent)),
        Divider(color: c.border),
        line(t('budget.leftInBudget'), fmt(ctx, left), bold: true, color: left < 0 ? c.danger : null),
        const SizedBox(height: 6),
        line(t('budget.safeToday'), fmt(ctx, safe)),
        line(t('budget.daysLeftLabel'), '$daysLeft'),
        line(t('budget.projected'), fmt(ctx, projected), color: projected > budget && budget > 0 ? c.danger : null),
        line(t('budget.income'), fmt(ctx, income, sign: true), color: c.success),
        const SizedBox(height: Nz.s3),
        Text(t('budget.leftExplain'), style: NzText.small.copyWith(color: c.textMuted)),
      ]);
    });
  }
}

class _HeroTile extends StatelessWidget {
  final String label, value, sub;
  const _HeroTile({required this.label, required this.value, required this.sub});
  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A1206);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: ink.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Nz.r3)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.small.copyWith(color: ink.withValues(alpha: 0.65))),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: NzText.number(20).copyWith(color: ink))),
        if (sub.isNotEmpty) Text(sub, style: NzText.tiny.copyWith(color: ink.withValues(alpha: 0.6))),
      ]),
    );
  }
}

// ───────────────────────────── Today ─────────────────────────────

class TodayStrip extends StatelessWidget {
  final List<Txn> txns;
  const TodayStrip({super.key, required this.txns});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final d = today();
    final todays = txns.where((x) => sameDay(x.date, d)).toList();
    final spent = todays.where((x) => x.type == TxnType.expense).fold(0.0, (a, x) => a + x.amount);
    final n = todays.length;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Overline(t('budget.spentToday')),
              const SizedBox(height: 6),
              AnimatedNumber(value: spent, format: (v) => fmt(context, v), style: NzText.number(30).copyWith(color: c.text)),
            ]),
          ),
          MetaItem(icon: Icons.receipt_long_rounded, text: t('budget.txnCount', {'n': n})),
        ]),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Expanded(child: NzButton(label: t('budget.addExpense'), icon: Icons.remove_rounded, kind: BtnKind.solid, expand: true, onTap: () => showTxnEditor(context))),
          const SizedBox(width: Nz.s2),
          Expanded(child: NzButton(label: t('budget.addIncome'), icon: Icons.add_rounded, kind: BtnKind.ghost, expand: true, onTap: () => showTxnEditor(context, type: TxnType.income))),
        ]),
      ]),
    );
  }
}

// ───────────────────────────── Daily bars ─────────────────────────────

class DailyPanel extends StatelessWidget {
  final (DateTime, DateTime) period;
  final List<Txn> txns;
  final double budget, avg;
  const DailyPanel({super.key, required this.period, required this.txns, required this.budget, required this.avg});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final values = dailySpend(txns, period.$1, period.$2);
    final allowance = values.isEmpty ? 0.0 : budget / values.length;
    final ti = dateOnly(DateTime.now()).difference(dateOnly(period.$1)).inDays;
    return Panel(
      title: t('budget.daily'),
      subtitle: t('budget.allowance', {'v': fmt(context, allowance)}),
      trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(fmt(context, avg), style: NzText.number(16).copyWith(color: c.text)),
        Text(t('budget.avgPerDay'), style: NzText.tiny.copyWith(color: c.textMuted)),
      ]),
      child: DailyBars(values: values, start: period.$1, todayIndex: (ti >= 0 && ti < values.length) ? ti : null, avg: avg),
    );
  }
}

// ───────────────────────────── Categories ─────────────────────────────

class CategoryPanel extends StatelessWidget {
  final (DateTime, DateTime) period;
  final List<Txn> txns;
  const CategoryPanel({super.key, required this.period, required this.txns});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final shares = categoryShares(txns, period.$1, period.$2);
    final total = shares.fold(0.0, (a, x) => a + x.amount);
    if (shares.isEmpty) {
      return Panel(title: t('budget.byCategory'), child: Padding(padding: const EdgeInsets.symmetric(vertical: Nz.s4), child: Center(child: Text(t('budget.noSpendYet'), style: NzText.small.copyWith(color: c.textMuted)))));
    }
    final donut = Donut(
      size: 132,
      stroke: 14,
      parts: [for (final s in shares) (s.amount, catColor(app.categoryOf(s.id)))],
      center: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(fmt(context, total, compact: true), style: NzText.number(20).copyWith(color: c.text)),
        Text(t('budget.spent'), style: NzText.tiny.copyWith(color: c.textMuted)),
      ]),
    );
    final rows = Column(children: [
      for (var i = 0; i < shares.length; i++) ...[
        if (i > 0) const SizedBox(height: Nz.s3),
        _CatRow(share: shares[i], period: period, txns: txns),
      ],
    ]);
    return Panel(
      title: t('budget.byCategory'),
      child: Column(children: [
        Center(child: donut),
        const SizedBox(height: Nz.s4),
        rows,
      ]),
    );
  }
}

class _CatRow extends StatelessWidget {
  final CatShare share;
  final (DateTime, DateTime) period;
  final List<Txn> txns;
  const _CatRow({required this.share, required this.period, required this.txns});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final cat = context.app.categoryOf(share.id);
    final color = catColor(cat);
    final limit = cat?.monthlyLimit ?? 0;
    final over = limit > 0 && share.amount > limit;
    return Pressable(
      scale: 0.99,
      onTap: () => showDetail<void>(context, title: catLabel(cat), subtitle: fmt(context, share.amount), builder: (ctx) {
        final l = txns.where((x) => x.type == TxnType.expense && x.categoryId == share.id && !dateOnly(x.date).isBefore(dateOnly(period.$1)) && !dateOnly(x.date).isAfter(dateOnly(period.$2))).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        return Column(children: [for (final x in l) TxnRow(txn: x)]);
      }),
      child: Row(children: [
      IconTile(iconKey: cat?.icon ?? 'tag', color: color, size: 36),
      const SizedBox(width: Nz.s3),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(catLabel(cat), maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text))),
            Text(fmt(context, share.amount), style: NzText.bodyStrong.copyWith(color: over ? c.danger : c.text)),
          ]),
          const SizedBox(height: 5),
          ProgressLine(value: limit > 0 ? share.amount / limit : share.share, color: over ? c.danger : color, height: 4),
          const SizedBox(height: 4),
          Text(
            limit > 0 ? t('budget.ofLimit', {'p': pct(share.amount / limit), 'v': fmt(context, limit)}) : pct(share.share),
            style: NzText.tiny.copyWith(color: over ? c.danger : c.textMuted),
          ),
        ]),
      ),
    ]),
    );
  }
}

// ───────────────────────────── Insights ─────────────────────────────

class InsightsPanel extends StatelessWidget {
  final (DateTime, DateTime) period;
  final List<Txn> txns;
  final PeriodSummary sum;
  final int elapsed, total;
  final double projected;
  const InsightsPanel({super.key, required this.period, required this.txns, required this.sum, required this.elapsed, required this.total, required this.projected});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final s = app.settings;
    final avg = avgPerDay(sum.expenses, elapsed);
    final rate = savingsRate(sum.income, sum.expenses);
    final shares = categoryShares(txns, period.$1, period.$2);
    final top = shares.isEmpty ? null : shares.first;
    final prev = shiftPeriod(period, -1, s.monthStartDay);
    final prevEnd = prev.$1.add(Duration(days: elapsed - 1));
    final prevSame = sumTxns(txns, TxnType.expense, prev.$1, prevEnd.isAfter(prev.$2) ? prev.$2 : prevEnd);
    final delta = changePct(sum.expenses, prevSame);
    final over = projected - s.monthlyBudget;

    final tiles = <Widget>[
      _Stat(label: t('budget.avgPerDay'), value: fmt(context, avg), sub: t('budget.daysIn', {'n': elapsed})),
      _Stat(
        label: t('budget.projected'),
        value: fmt(context, projected),
        sub: s.monthlyBudget <= 0 ? '' : (over > 0 ? t('budget.overBy', {'v': fmt(context, over)}) : t('budget.withinBudget')),
        subColor: s.monthlyBudget <= 0 ? null : (over > 0 ? c.danger : c.success),
      ),
      _Stat(label: t('budget.savingsRate'), value: rate == null ? '—' : pct(rate), sub: t('budget.ofIncome'), subColor: rate != null && rate < 0 ? c.danger : null),
      _Stat(label: t('budget.biggest'), value: top == null ? '—' : catLabel(app.categoryOf(top.id)), sub: top == null ? '' : fmt(context, top.amount), small: true),
      _Stat(
        label: t('budget.vsLast'),
        value: delta == null ? '—' : '${delta >= 0 ? '+' : '−'}${(delta.abs() * 100).round()}%',
        sub: t('budget.sameDays'),
        subColor: delta == null ? null : (delta > 0 ? c.danger : c.success),
        valueColor: delta == null ? null : (delta > 0 ? c.danger : c.success),
      ),
    ];

    final cw = visitCount(txns, 'cat-coworking', period.$1, period.$2);
    final hg = visitCount(txns, 'cat-hangout', period.$1, period.$2);
    final cwSum = sumTxns(txns, TxnType.expense, period.$1, period.$2, categoryId: 'cat-coworking');
    final hgSum = sumTxns(txns, TxnType.expense, period.$1, period.$2, categoryId: 'cat-hangout');

    return Panel(
      title: t('budget.insights'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final w = (box.maxWidth - Nz.s2) / 2;
          return Wrap(spacing: Nz.s2, runSpacing: Nz.s2, children: [for (final x in tiles) SizedBox(width: w, child: x)]);
        }),
        if (app.categoryOf('cat-coworking') != null && app.categoryOf('cat-hangout') != null) ...[
        const SizedBox(height: Nz.s3),
        Container(
          padding: const EdgeInsets.all(Nz.s3),
          decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t('budget.cwVsHang'), style: NzText.smallStrong.copyWith(color: c.textMuted)),
            const SizedBox(height: Nz.s3),
            Row(children: [
              Expanded(child: _Versus(iconKey: 'laptop_coffee', title: catLabel(app.categoryOf('cat-coworking')), amount: fmt(context, cwSum), visits: cw, color: paletteColor(app.categoryOf('cat-coworking')?.color ?? 2))),
              Container(width: 1, height: 44, color: c.border),
              Expanded(child: _Versus(iconKey: 'coffee', title: catLabel(app.categoryOf('cat-hangout')), amount: fmt(context, hgSum), visits: hg, color: paletteColor(app.categoryOf('cat-hangout')?.color ?? 1), right: true)),
            ]),
            const SizedBox(height: Nz.s3),
            PillBar(height: 22, segments: [PillSeg(cwSum, PillTone.moving), PillSeg(hgSum, PillTone.done)]),
          ]),
        ),
        ],
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value, sub;
  final Color? subColor, valueColor;
  final bool small;
  const _Stat({required this.label, required this.value, this.sub = '', this.subColor, this.valueColor, this.small = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.all(Nz.s3),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.small.copyWith(color: c.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: (small ? NzText.h3 : NzText.number(22)).copyWith(color: valueColor ?? c.text)),
        ),
        const SizedBox(height: 3),
        Text(sub.isEmpty ? ' ' : sub, style: NzText.tiny.copyWith(color: subColor ?? c.textFaint), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class _Versus extends StatelessWidget {
  final String iconKey, title, amount;
  final int visits;
  final Color color;
  final bool right;
  const _Versus({required this.iconKey, required this.title, required this.amount, required this.visits, required this.color, this.right = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final info = Column(crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
      Text(title, style: NzText.smallStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
      Text(amount, style: NzText.number(16).copyWith(color: c.text)),
      Text(t('budget.visits', {'n': visits}), style: NzText.tiny.copyWith(color: c.textMuted)),
    ]);
    final icon = IconTile(iconKey: iconKey, color: color, size: 34);
    return Padding(
      padding: EdgeInsets.only(left: right ? Nz.s3 : 0, right: right ? 0 : Nz.s3),
      child: Row(mainAxisAlignment: right ? MainAxisAlignment.end : MainAxisAlignment.start, children: right ? [Flexible(child: info), const SizedBox(width: 8), icon] : [icon, const SizedBox(width: 8), Flexible(child: info)]),
    );
  }
}

// ───────────────────────────── 6-period comparison ─────────────────────────────

class ComparePanel extends StatefulWidget {
  final List<Txn> txns;
  final int startDay;
  const ComparePanel({super.key, required this.txns, required this.startDay});
  @override
  State<ComparePanel> createState() => _ComparePanelState();
}

class _ComparePanelState extends State<ComparePanel> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final periods = recentPeriods(widget.txns, widget.startDay, 6);
    // label by the month in which the period ends (the month the salary funds)
    final labels = [for (final p in periods) monthName(p.to.month, lang, short: true)];
    Widget legend(Color col, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(text, style: NzText.tiny.copyWith(color: c.textMuted)),
        ]);
    return Panel(
      title: t('budget.last6'),
      subtitle: t('budget.tapForDetail'),
      onTap: () => setState(() => _open = !_open),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        legend(c.accent, t('budget.spent')),
        const SizedBox(width: 10),
        legend(c.pillDone, t('budget.income')),
        const SizedBox(width: 6),
        AnimatedRotation(turns: _open ? 0.5 : 0, duration: Nz.fast, child: Icon(Icons.expand_more_rounded, size: 18, color: c.textMuted)),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CompareBars(
          expenses: [for (final p in periods) p.expenses],
          income: [for (final p in periods) p.income],
          labels: labels,
          tips: [for (final p in periods) '${shortDate(p.from, lang)} – ${shortDate(p.to, lang)}\n${t('budget.spent')} ${fmt(context, p.expenses)}\n${t('budget.income')} ${fmt(context, p.income)}'],
        ),
        AnimatedSize(
          duration: Nz.med,
          curve: Nz.ease,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Column(children: [
                  const SizedBox(height: Nz.s3),
                  for (final p in periods.reversed)
                    Pressable(
                      scale: 0.99,
                      onTap: () => budgetRange.value = BudgetRange(RangeKind.month, p.from),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${monthName(p.to.month, lang)} ${p.to.year}', style: NzText.bodyStrong.copyWith(color: c.text)),
                              Text('${shortDate(p.from, lang)} – ${shortDate(p.to, lang)}', style: NzText.tiny.copyWith(color: c.textFaint)),
                            ]),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(fmt(context, -p.expenses), style: NzText.smallStrong.copyWith(color: c.text)),
                            Text(fmt(context, p.income, sign: true), style: NzText.smallStrong.copyWith(color: c.success)),
                          ]),
                          const SizedBox(width: 6),
                          Icon(Icons.chevron_right_rounded, size: 18, color: c.textFaint),
                        ]),
                      ),
                    ),
                ]),
        ),
      ]),
    );
  }
}
