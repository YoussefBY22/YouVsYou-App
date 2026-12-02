import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import '../txn_editor.dart';
import 'common.dart';
import 'overview.dart' show periodLabel;

/// Transactions tab: search + filters, month navigation, day-grouped list with swipe-to-delete.
class TransactionsTab extends StatefulWidget {
  final bool wide;
  const TransactionsTab({super.key, required this.wide});
  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  final _search = TextEditingController();
  int _offset = 0;
  TxnType? _type;
  String? _cat;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _delete(AppState app, Txn x) {
    final messenger = ScaffoldMessenger.of(context);
    app.txns.remove(x.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(t('budget.deleted')),
        duration: const Duration(seconds: 3),
        persist: false,
        action: SnackBarAction(label: t('common.undo'), onPressed: () => app.txns.save(x)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final period = shiftPeriod(app.currentBudgetPeriod, _offset, app.settings.monthStartDay);
    final a = period.$1, b = period.$2;
    final all = app.txns.all.where((x) {
      final d = dateOnly(x.date);
      return !d.isBefore(a) && !d.isAfter(b);
    }).toList();
    final q = _search.text.trim().toLowerCase();
    final filtered = all.where((x) {
      if (_type != null && x.type != _type) return false;
      if (_cat != null && x.categoryId != _cat) return false;
      if (q.isNotEmpty) {
        final name = catLabel(app.categoryOf(x.categoryId)).toLowerCase();
        final goal = app.savings.byId(x.savingsId)?.name.toLowerCase() ?? '';
        if (!x.note.toLowerCase().contains(q) && !name.contains(q) && !goal.contains(q) && !x.amount.toString().contains(q)) return false;
      }
      return true;
    }).toList();
    final sum = summarize(all, a, b);
    final groups = groupByDay(filtered);
    final cats = app.categories.all.where((x) => !x.archived && (_type == null || _type == x.kind) && (_type == null || _type == TxnType.expense || _type == TxnType.income)).toList()
      ..sort((x, y) => x.order.compareTo(y.order));

    final filters = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          NzIconButton(icon: Icons.chevron_left_rounded, onTap: () => setState(() => _offset--)),
          Expanded(
            child: Column(children: [
              Text(_offset == 0 ? t('budget.currentPeriod') : periodLabel(context, period), style: NzText.h3.copyWith(color: c.text)),
              Text(_offset == 0 ? periodLabel(context, period) : monthName(b.month, app.settings.lang), style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
          NzIconButton(icon: Icons.chevron_right_rounded, onTap: _offset >= 0 ? null : () => setState(() => _offset++)),
        ]),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Expanded(child: _Mini(label: t('budget.spent'), value: fmt(context, sum.expenses))),
          const SizedBox(width: Nz.s2),
          Expanded(child: _Mini(label: t('budget.income'), value: fmt(context, sum.income), color: c.success)),
          const SizedBox(width: Nz.s2),
          Expanded(child: _Mini(label: t('budget.saved'), value: fmt(context, sum.saved), color: c.info)),
        ]),
        const SizedBox(height: Nz.s3),
        NzField(controller: _search, hint: t('budget.search'), icon: Icons.search_rounded, onChanged: (_) => setState(() {})),
        const SizedBox(height: Nz.s3),
        ChoiceRow<TxnType?>(
          values: const [null, TxnType.expense, TxnType.income, TxnType.saving, TxnType.investment],
          selected: _type,
          wrap: !widget.wide ? false : true,
          label: (v) => v == null ? t('common.all') : typeLabel(v),
          onSelect: (v) => setState(() {
            _type = v;
            _cat = null;
          }),
        ),
        if (cats.isNotEmpty) ...[
          const SizedBox(height: Nz.s2),
          ChoiceRow<String?>(
            values: [null, for (final x in cats) x.id],
            selected: _cat,
            wrap: widget.wide,
            label: (v) => v == null ? t('budget.allCategories') : catLabel(app.categoryOf(v)),
            icon: (v) => v == null ? null : NzIcons.of(app.categoryOf(v)?.icon ?? 'tag'),
            onSelect: (v) => setState(() => _cat = v),
          ),
        ],
      ]),
    );

    final list = filtered.isEmpty
        ? Panel(child: EmptyState(icon: Icons.receipt_long_rounded, title: t('budget.noTxns'), body: t('budget.noTxnsBody')))
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (i > 0) const SizedBox(height: Nz.s3),
              _DayGroup(day: groups[i].$1, txns: groups[i].$2, onDelete: (x) => _delete(app, x)),
            ],
          ]);

    if (widget.wide) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 340, child: filters),
        const SizedBox(width: Nz.s4),
        Expanded(child: list),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [filters, const SizedBox(height: Nz.s3), list]);
  }
}

class _Mini extends StatelessWidget {
  final String label, value;
  final Color? color;
  const _Mini({required this.label, required this.value, this.color});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.tiny.copyWith(color: c.textMuted)),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: NzText.number(15).copyWith(color: color ?? c.text))),
      ]),
    );
  }
}

class _DayGroup extends StatelessWidget {
  final DateTime day;
  final List<Txn> txns;
  final void Function(Txn) onDelete;
  const _DayGroup({required this.day, required this.txns, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final spent = txns.where((x) => x.type == TxnType.expense).fold(0.0, (s, x) => s + x.amount);
    final inc = txns.where((x) => x.type == TxnType.income).fold(0.0, (s, x) => s + x.amount);
    final diff = dateOnly(day).difference(today()).inDays;
    final title = diff == 0 ? t('common.today') : (diff == -1 ? t('common.yesterday') : longDate(day, lang));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: NzText.smallStrong.copyWith(color: c.textMuted))),
          if (inc > 0) Padding(padding: const EdgeInsets.only(right: 10), child: Text(fmt(context, inc, sign: true), style: NzText.smallStrong.copyWith(color: c.success))),
          if (spent > 0) Text(fmt(context, -spent), style: NzText.smallStrong.copyWith(color: c.text)),
        ]),
      ),
      Container(
        decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.r4), border: Border.all(color: c.border)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < txns.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.border),
            Dismissible(
              key: ValueKey(txns[i].id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: c.danger.withValues(alpha: 0.9),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 22),
                child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              ),
              onDismissed: (_) => onDelete(txns[i]),
              child: TxnRow(txn: txns[i]),
            ),
          ],
        ]),
      ),
    ]);
  }
}

/// One transaction line: icon, category, note · time, amount.
class TxnRow extends StatelessWidget {
  final Txn txn;
  const TxnRow({super.key, required this.txn});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final cat = app.categoryOf(txn.categoryId);
    final goal = app.savings.byId(txn.savingsId);
    final flow = txn.type == TxnType.expense || txn.type == TxnType.income;
    final icon = flow ? (cat?.icon ?? 'tag') : (goal?.icon ?? (txn.type == TxnType.investment ? 'invest' : 'piggy'));
    final color = flow ? catColor(cat) : (goal != null ? paletteColor(goal.color) : (txn.type == TxnType.investment ? c.accent : c.info));
    final title = flow ? catLabel(cat) : (goal?.name ?? typeLabel(txn.type));
    final sub = [if (txn.note.isNotEmpty) txn.note else if (!flow) typeLabel(txn.type), hm(txn.date)].join('  ·  ');
    return Container(
      color: c.panel,
      child: InkWell(
        onTap: () => showTxnEditor(context, txn: txn),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Nz.s4, vertical: 11),
          child: Row(children: [
            IconTile(iconKey: icon, color: color, size: 38),
            const SizedBox(width: Nz.s3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.textMuted)),
              ]),
            ),
            const SizedBox(width: Nz.s2),
            Text(txnAmountText(context, txn), style: NzText.number(16, w: FontWeight.w500).copyWith(color: typeColor(c, txn.type))),
          ]),
        ),
      ),
    );
  }
}
