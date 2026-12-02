import '../../../features/tutorial/tutorial_target.dart';
import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import 'common.dart';

/// Range shown by the Overview and Flux tabs (shared, so both stay in sync).
final budgetRange = ValueNotifier<BudgetRange>(BudgetRange(RangeKind.month, today()));

DateTime? firstTxnDay(AppState app) {
  if (app.txns.all.isEmpty) return null;
  return app.txns.all.map((x) => x.date).reduce((a, b) => a.isBefore(b) ? a : b);
}

DateRange resolveRange(AppState app, BudgetRange r) => r.resolve(app.settings.monthStartDay, firstDay: firstTxnDay(app));

bool rangeIsNow(AppState app, BudgetRange r) => r.kind == RangeKind.all || r.containsDay(today(), app.settings.monthStartDay);

String rangeTitle(AppState app, BudgetRange r) {
  final lang = app.settings.lang;
  final p = resolveRange(app, r);
  return switch (r.kind) {
    RangeKind.day => sameDay(p.$1, today()) ? t('common.today') : longDate(p.$1, lang),
    RangeKind.month => rangeIsNow(app, r) ? t('budget.currentPeriod') : '${monthName(p.$2.month, lang)} ${p.$2.year}',
    RangeKind.year => '${p.$1.year}',
    RangeKind.all => t('budget.range.all'),
  };
}

String rangeSubtitle(AppState app, BudgetRange r) {
  final lang = app.settings.lang;
  final p = resolveRange(app, r);
  return switch (r.kind) {
    RangeKind.day => weekdayName(p.$1.weekday, lang),
    RangeKind.all => t('budget.range.since', {'d': '${shortDate(p.$1, lang)} ${p.$1.year}'}),
    _ => '${shortDate(p.$1, lang)} – ${shortDate(p.$2, lang)}',
  };
}

/// Rebuilds [builder] whenever the chosen range changes.
class RangeListener extends StatelessWidget {
  final Widget Function(BuildContext, BudgetRange) builder;
  const RangeListener({super.key, required this.builder});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<BudgetRange>(valueListenable: budgetRange, builder: (ctx, r, _) => builder(ctx, r));
}

/// Day / Month / Year / All + arrows. Tapping the title opens the money calendar.
class RangeBar extends StatelessWidget {
  const RangeBar({super.key});
  @override
  Widget build(BuildContext context) => TutorialTarget(id: 'budget.range', child: RangeListener(builder: (context, _) => _bar(context)));

  Widget _bar(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final r = budgetRange.value;
    final sd = app.settings.monthStartDay;
    final atEnd = r.kind == RangeKind.all || rangeIsNow(app, r);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        NzIconButton(icon: Icons.chevron_left_rounded, onTap: r.kind == RangeKind.all ? null : () => budgetRange.value = r.shift(-1, sd)),
        Expanded(
          child: Pressable(
            scale: 0.97,
            onTap: () => showMoneyCalendar(context),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(rangeTitle(app, r), maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.h3.copyWith(color: c.text))),
                const SizedBox(width: 6),
                Icon(Icons.calendar_month_rounded, size: 16, color: c.accent),
              ]),
              Text(rangeSubtitle(app, r), style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
        ),
        NzIconButton(icon: Icons.chevron_right_rounded, onTap: atEnd ? null : () => budgetRange.value = r.shift(1, sd)),
      ]),
      const SizedBox(height: Nz.s2),
      SlidingTabs(
        tabs: [for (final k in RangeKind.values) t('budget.range.${k.name}')],
        index: r.kind.index,
        expand: true,
        onChanged: (i) {
          final p = resolveRange(app, r);
          final keep = r.containsDay(today(), sd) ? today() : p.$1;
          budgetRange.value = BudgetRange(RangeKind.values[i], keep);
        },
      ),
    ]);
  }
}

String _short(double v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k' : v.round().toString();

/// Calendar of the whole history: each day with what was spent and earned,
/// a year view, and the lifetime totals.
Future<void> showMoneyCalendar(BuildContext context) {
  final app = context.appRead;
  final r = resolveRange(app, budgetRange.value);
  var month = DateTime(r.$2.year, r.$2.month);
  if (month.isAfter(DateTime(today().year, today().month))) month = DateTime(today().year, today().month);
  var yearView = false;
  return showDetail<void>(
    context,
    title: t('budget.calendar'),
    subtitle: t('budget.calendarHint'),
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      final c = NzColors.of(ctx);
      final lang = app.settings.lang;
      final txns = app.txns.all;
      void pick(BudgetRange x) {
        budgetRange.value = x;
        Navigator.of(ctx).pop();
      }

      Widget head(String label, VoidCallback prev, VoidCallback? next, VoidCallback onLabel) => Row(children: [
            NzIconButton(icon: Icons.chevron_left_rounded, size: 34, onTap: prev),
            Expanded(
              child: Pressable(
                onTap: onLabel,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(label, style: NzText.h3.copyWith(color: c.text)),
                  const SizedBox(width: 4),
                  Icon(Icons.unfold_more_rounded, size: 16, color: c.textMuted),
                ]),
              ),
            ),
            NzIconButton(icon: Icons.chevron_right_rounded, size: 34, onTap: next),
          ]);

      Widget totals(double spent, double earned) => Row(children: [
            Expanded(child: _Tot(label: t('budget.spent'), value: fmt(ctx, spent), color: c.text)),
            const SizedBox(width: 8),
            Expanded(child: _Tot(label: t('budget.earned'), value: fmt(ctx, earned), color: c.success)),
          ]);

      final nowMonth = DateTime(today().year, today().month);
      final body = <Widget>[];
      if (!yearView) {
        final last = DateTime(month.year, month.month + 1, 0);
        final days = dayTotals(txns, month, last);
        final lead = month.weekday - 1;
        final cells = <Widget>[
          for (var w = 1; w <= 7; w++) Center(child: Text(weekdayName(w, lang, short: true), style: NzText.tiny.copyWith(color: c.textFaint))),
          for (var i = 0; i < lead; i++) const SizedBox.shrink(),
          for (var d = 1; d <= last.day; d++)
            Builder(builder: (_) {
              final day = DateTime(month.year, month.month, d);
              final v = days[dayKey(day)];
              final isToday = sameDay(day, today());
              final future = day.isAfter(today());
              return Pressable(
                scale: 0.92,
                onTap: future ? null : () => pick(BudgetRange(RangeKind.day, day)),
                child: Container(
                  decoration: BoxDecoration(
                    color: v == null ? c.panelAlt.withValues(alpha: future ? 0.3 : 1) : c.panelAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isToday ? c.accent : c.border),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$d', style: NzText.smallStrong.copyWith(color: future ? c.textFaint : c.text)),
                    if (v != null && v.$1 > 0) Text('-${_short(v.$1)}', style: NzText.tiny.copyWith(fontSize: 9, color: c.danger)),
                    if (v != null && v.$2 > 0) Text('+${_short(v.$2)}', style: NzText.tiny.copyWith(fontSize: 9, color: c.success)),
                  ]),
                ),
              );
            }),
        ];
        final sumM = summarize(txns, month, last);
        body.addAll([
          head('${monthName(month.month, lang)} ${month.year}', () => set(() => month = DateTime(month.year, month.month - 1)),
              month.isBefore(nowMonth) ? () => set(() => month = DateTime(month.year, month.month + 1)) : null, () => set(() => yearView = true)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 0.72,
            children: cells,
          ),
          const SizedBox(height: 10),
          totals(sumM.expenses, sumM.income),
          const SizedBox(height: 8),
          NzButton(label: t('budget.seeMonth'), kind: BtnKind.ghost, small: true, expand: true, onTap: () => pick(BudgetRange(RangeKind.month, DateTime(month.year, month.month, app.settings.monthStartDay.clamp(1, 28))))),
        ]);
      } else {
        final months = monthsOfYear(txns, month.year);
        body.addAll([
          head('${month.year}', () => set(() => month = DateTime(month.year - 1, month.month)), month.year < today().year ? () => set(() => month = DateTime(month.year + 1, month.month)) : null,
              () => set(() => yearView = false)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.25,
            children: [
              for (var m = 0; m < 12; m++)
                Pressable(
                  onTap: () => set(() {
                    month = DateTime(month.year, m + 1);
                    yearView = false;
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(monthName(m + 1, lang, short: true), style: NzText.smallStrong.copyWith(color: c.text)),
                      Text('-${_short(months[m].expenses)}', style: NzText.tiny.copyWith(color: c.danger)),
                      Text('+${_short(months[m].income)}', style: NzText.tiny.copyWith(color: c.success)),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          totals(months.fold(0.0, (s, x) => s + x.expenses), months.fold(0.0, (s, x) => s + x.income)),
          const SizedBox(height: 8),
          NzButton(label: t('budget.seeYear'), kind: BtnKind.ghost, small: true, expand: true, onTap: () => pick(BudgetRange(RangeKind.year, DateTime(month.year, 6, 1)))),
        ]);
      }

      // lifetime
      final first = firstTxnDay(app) ?? today();
      final life = summarize(txns, first, today().add(const Duration(days: 3650)));
      final cats = categoryShares(txns, first, today().add(const Duration(days: 3650))).take(5).toList();
      body.addAll([
        const SizedBox(height: Nz.s4),
        Divider(color: c.border, height: 1),
        const SizedBox(height: Nz.s3),
        Text(t('budget.lifetime', {'d': '${shortDate(first, lang)} ${first.year}'}), style: NzText.overline.copyWith(color: c.textFaint)),
        const SizedBox(height: 8),
        totals(life.expenses, life.income),
        const SizedBox(height: 8),
        for (final s in cats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              IconTile(iconKey: app.categoryOf(s.id)?.icon ?? 'tag', color: catColor(app.categoryOf(s.id)), size: 28),
              const SizedBox(width: 10),
              Expanded(child: Text(catLabel(app.categoryOf(s.id)), style: NzText.body.copyWith(color: c.text))),
              Text('${fmt(ctx, s.amount)} · ${pct(s.share)}', style: NzText.smallStrong.copyWith(color: c.textMuted)),
            ]),
          ),
        const SizedBox(height: 8),
        NzButton(label: t('budget.seeAll'), kind: BtnKind.ghost, small: true, expand: true, onTap: () => pick(BudgetRange(RangeKind.all, today()))),
      ]);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body);
    }),
  );
}

class _Tot extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Tot({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.tiny.copyWith(color: c.textMuted)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: NzText.number(16).copyWith(color: color))),
      ]),
    );
  }
}
