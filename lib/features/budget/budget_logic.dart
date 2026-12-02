/// Pure budget computations (no Flutter): periods, projections, rankings.
library;

import '../../core/utils/dates.dart';
import '../../data/models/models.dart';
import '../../logic/stats.dart';

typedef DateRange = (DateTime, DateTime);

/// Totals of one budget period.
class PeriodSummary {
  final DateTime from, to;
  final double expenses, income, saving, investment;
  const PeriodSummary(this.from, this.to, this.expenses, this.income, this.saving, this.investment);
  double get saved => saving + investment;

  /// Income − expenses − savings/investments.
  double get net => income - expenses - saved;
}

PeriodSummary summarize(Iterable<Txn> txns, DateTime from, DateTime to) => PeriodSummary(
      from,
      to,
      sumTxns(txns, TxnType.expense, from, to),
      sumTxns(txns, TxnType.income, from, to),
      sumTxns(txns, TxnType.saving, from, to),
      sumTxns(txns, TxnType.investment, from, to),
    );

/// The budget period [delta] periods away from [p] (negative = past).
DateRange shiftPeriod(DateRange p, int delta, int startDay) {
  final sd = startDay.clamp(1, 28);
  final start = DateTime(p.$1.year, p.$1.month + delta, sd);
  final end = DateTime(start.year, start.month + 1, sd).subtract(const Duration(days: 1));
  return (start, end);
}

/// The last [count] periods ending with the one that contains [now] (oldest first).
List<PeriodSummary> recentPeriods(Iterable<Txn> txns, int startDay, int count, {DateTime? now}) {
  final cur = budgetPeriod(now ?? today(), startDay);
  final list = txns.toList();
  return [
    for (var i = count - 1; i >= 0; i--)
      () {
        final p = shiftPeriod(cur, -i, startDay);
        return summarize(list, p.$1, p.$2);
      }(),
  ];
}

int periodLength(DateRange p) => dateOnly(p.$2).difference(dateOnly(p.$1)).inDays + 1;

/// Days elapsed in the period including [now] (1..length).
int daysElapsed(DateRange p, DateTime now) {
  final d = dateOnly(now).difference(dateOnly(p.$1)).inDays + 1;
  return d.clamp(1, periodLength(p));
}

/// Days remaining including today (min 1 while the period is running, 0 after it ended).
int daysRemaining(DateRange p, DateTime now) {
  final n = dateOnly(now);
  if (n.isAfter(dateOnly(p.$2))) return 0;
  if (n.isBefore(dateOnly(p.$1))) return periodLength(p);
  return dateOnly(p.$2).difference(n).inDays + 1;
}

double safePerDay(double left, int daysLeft) => (daysLeft <= 0 || left <= 0) ? 0 : left / daysLeft;

double avgPerDay(double spent, int elapsed) => elapsed <= 0 ? 0 : spent / elapsed;

double projectedSpend(double spent, int elapsed, int total) => avgPerDay(spent, elapsed) * total;

/// (income − expenses) / income, null when there is no income.
double? savingsRate(double income, double expenses) => income <= 0 ? null : (income - expenses) / income;

/// Relative change cur vs prev (null when prev is 0).
double? changePct(double cur, double prev) => prev <= 0 ? null : (cur - prev) / prev;

enum BudgetStatus { onTrack, watch, over }

BudgetStatus budgetStatus({required double budget, required double spent, required double projected}) {
  if (budget > 0 && spent > budget) return BudgetStatus.over;
  if (budget > 0 && projected > budget * 1.02) return BudgetStatus.watch;
  return BudgetStatus.onTrack;
}

/// Category ids ranked by how often they were used in the last [days] days (most used first).
/// Ties and unused categories keep the given order.
List<String> rankByUsage(Iterable<Txn> txns, List<String> ids, {int days = 60, DateTime? now}) {
  final from = dateOnly(now ?? DateTime.now()).subtract(Duration(days: days));
  final count = <String, int>{};
  for (final t in txns) {
    if (t.date.isBefore(from)) continue;
    count[t.categoryId] = (count[t.categoryId] ?? 0) + 1;
  }
  final order = {for (var i = 0; i < ids.length; i++) ids[i]: i};
  final out = [...ids];
  out.sort((a, b) {
    final c = (count[b] ?? 0).compareTo(count[a] ?? 0);
    return c != 0 ? c : order[a]!.compareTo(order[b]!);
  });
  return out;
}

class CatShare {
  final String id;
  final double amount;
  final double share; // 0..1 of total
  const CatShare(this.id, this.amount, this.share);
}

/// Expense categories of a range sorted by amount.
List<CatShare> categoryShares(Iterable<Txn> txns, DateTime from, DateTime to) {
  final m = spendByCategory(txns, from, to);
  final total = m.values.fold(0.0, (a, b) => a + b);
  final list = m.entries.map((e) => CatShare(e.key, e.value, total <= 0 ? 0 : e.value / total)).toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
  return list;
}

/// Number of expense transactions of a category in a range.
int visitCount(Iterable<Txn> txns, String categoryId, DateTime from, DateTime to) {
  final a = dateOnly(from), b = dateOnly(to);
  var n = 0;
  for (final t in txns) {
    if (t.type != TxnType.expense || t.categoryId != categoryId) continue;
    final d = dateOnly(t.date);
    if (!d.isBefore(a) && !d.isAfter(b)) n++;
  }
  return n;
}

/// Amount to put aside per month to reach [target] by [deadline]. 0 when done or no deadline.
double monthlyNeeded(double target, double saved, DateTime? deadline, {DateTime? now}) {
  if (deadline == null || target <= 0 || saved >= target) return 0;
  final n = dateOnly(now ?? DateTime.now());
  final days = dateOnly(deadline).difference(n).inDays;
  final months = days <= 0 ? 1.0 : (days / 30.4).clamp(1.0, 1200.0);
  return (target - saved) / months;
}

/// Transactions grouped by day, newest day first, newest transaction first inside a day.
List<(DateTime, List<Txn>)> groupByDay(Iterable<Txn> txns) {
  final m = <String, List<Txn>>{};
  for (final t in txns) {
    m.putIfAbsent(dayKey(t.date), () => []).add(t);
  }
  final keys = m.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final k in keys) (parseDayKey(k), (m[k]!..sort((a, b) => b.date.compareTo(a.date))))
  ];
}

/// Next buffer content after pressing a [NumberPad] key.
String applyAmountKey(String cur, String key) {
  if (key == 'del') return cur.isEmpty ? cur : cur.substring(0, cur.length - 1);
  if (key == '.') {
    if (cur.contains('.')) return cur;
    return cur.isEmpty ? '0.' : '$cur.';
  }
  if (cur.contains('.') && cur.split('.')[1].length >= 3) return cur;
  if (cur.length >= 9) return cur;
  if (cur == '0') return key;
  return cur + key;
}

double parseAmount(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;

String amountText(double v) {
  if (v <= 0) return '';
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
}

// ───────────────────────────── Chosen range ─────────────────────────────

/// What the budget screens show: one day, one budget month, one year or everything.
enum RangeKind { day, month, year, all }

class BudgetRange {
  final RangeKind kind;
  final DateTime anchor; // any day inside the range
  const BudgetRange(this.kind, this.anchor);

  DateRange resolve(int startDay, {DateTime? firstDay, DateTime? now}) {
    final a = dateOnly(anchor);
    final n = dateOnly(now ?? DateTime.now());
    switch (kind) {
      case RangeKind.day:
        return (a, a);
      case RangeKind.month:
        return budgetPeriod(a, startDay);
      case RangeKind.year:
        return (DateTime(a.year), DateTime(a.year, 12, 31));
      case RangeKind.all:
        final f = firstDay == null ? n : dateOnly(firstDay);
        return (f.isAfter(n) ? n : f, n);
    }
  }

  BudgetRange shift(int delta, int startDay) => switch (kind) {
        RangeKind.day => BudgetRange(kind, DateTime(anchor.year, anchor.month, anchor.day + delta)),
        RangeKind.month => BudgetRange(kind, shiftPeriod(budgetPeriod(anchor, startDay), delta, startDay).$1),
        RangeKind.year => BudgetRange(kind, DateTime(anchor.year + delta, 6, 1)),
        RangeKind.all => this,
      };

  bool containsDay(DateTime d, int startDay) {
    final r = resolve(startDay);
    final x = dateOnly(d);
    return !x.isBefore(r.$1) && !x.isAfter(r.$2);
  }
}

/// Spent and earned per day (key = dayKey).
Map<String, (double, double)> dayTotals(Iterable<Txn> txns, DateTime from, DateTime to) {
  final a = dateOnly(from), b = dateOnly(to);
  final out = <String, (double, double)>{};
  for (final t in txns) {
    final d = dateOnly(t.date);
    if (d.isBefore(a) || d.isAfter(b)) continue;
    final cur = out[dayKey(d)] ?? (0.0, 0.0);
    if (t.type == TxnType.expense) out[dayKey(d)] = (cur.$1 + t.amount, cur.$2);
    if (t.type == TxnType.income) out[dayKey(d)] = (cur.$1, cur.$2 + t.amount);
  }
  return out;
}

/// The 12 calendar months of [year].
List<PeriodSummary> monthsOfYear(Iterable<Txn> txns, int year) => [
      for (var m = 1; m <= 12; m++) summarize(txns, DateTime(year, m), DateTime(year, m + 1, 0)),
    ];

/// One summary per calendar year, from the first transaction to now.
List<PeriodSummary> yearsOf(Iterable<Txn> txns, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final first = txns.isEmpty ? n.year : txns.map((x) => x.date.year).reduce((a, b) => a < b ? a : b);
  return [for (var y = first; y <= n.year; y++) summarize(txns, DateTime(y), DateTime(y, 12, 31))];
}
