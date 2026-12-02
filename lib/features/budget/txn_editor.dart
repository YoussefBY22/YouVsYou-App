import '../../ui/kit/kit.dart';
import 'budget_logic.dart';
import 'widgets/common.dart';

/// Fast add/edit of an expense, income, saving or investment.
Future<void> showTxnEditor(BuildContext context, {TxnType type = TxnType.expense, Txn? txn}) async {
  await showNzSheet<void>(
    context,
    maxWidth: 480,
    builder: (ctx) => _TxnEditor(initialType: txn?.type ?? type, txn: txn),
  );
}

class _TxnEditor extends StatefulWidget {
  final TxnType initialType;
  final Txn? txn;
  const _TxnEditor({required this.initialType, this.txn});
  @override
  State<_TxnEditor> createState() => _TxnEditorState();
}

class _TxnEditorState extends State<_TxnEditor> {
  late TxnType _type = widget.initialType;
  late final bool _negative = (widget.txn?.amount ?? 0) < 0; // a withdrawal from a savings goal
  late final TextEditingController _amount = TextEditingController(text: amountText((widget.txn?.amount ?? 0).abs()));
  String? _account;
  late final TextEditingController _note = TextEditingController(text: widget.txn?.note ?? '');
  late DateTime _date = dateOnly(widget.txn?.date ?? DateTime.now());
  String? _cat;
  String? _goal;
  bool _allCats = false;

  static const _types = [TxnType.expense, TxnType.income, TxnType.saving, TxnType.investment];

  @override
  void initState() {
    super.initState();
    _cat = widget.txn?.categoryId;
    _goal = widget.txn?.savingsId;
    _account = widget.txn == null ? context.appRead.defaultAccountId() : widget.txn!.accountId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _isFlow => _type == TxnType.expense || _type == TxnType.income;

  List<TxnCategory> _categories(AppState app) {
    final list = app.categories.all.where((c) => c.kind == _type && (!c.archived || c.id == widget.txn?.categoryId)).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final ranked = rankByUsage(app.txns.all.where((x) => x.type == _type), [for (final c in list) c.id]);
    final byId = {for (final c in list) c.id: c};
    return [for (final id in ranked) byId[id]!];
  }

  List<SavingsGoal> _goals(AppState app) {
    final list = app.savings.all.where((g) => g.isInvestment == (_type == TxnType.investment) && (!g.archived || g.id == widget.txn?.savingsId)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  void _setType(TxnType t) {
    if (t == _type) return;
    setState(() {
      _type = t;
      _cat = null;
      _goal = null;
      _allCats = false;
    });
  }

  Future<void> _save(AppState app, String catId) async {
    final typed = parseAmount(_amount.text);
    if (typed <= 0) return;
    final amount = _negative ? -typed : typed;
    final account = _isFlow ? _account : null;
    final now = DateTime.now();
    final old = widget.txn;
    DateTime when;
    if (old != null && sameDay(old.date, _date)) {
      when = old.date;
    } else if (sameDay(_date, now)) {
      when = now;
    } else {
      when = DateTime(_date.year, _date.month, _date.day, 12);
    }
    final goal = _isFlow ? null : _goal;
    if (old != null) {
      old
        ..type = _type
        ..amount = amount
        ..categoryId = catId
        ..note = _note.text.trim()
        ..date = when
        ..savingsId = goal
        ..accountId = account;
      app.txns.save(old);
    } else {
      app.addTxn(_type, amount, catId, note: _note.text.trim(), date: when, savingsId: goal, accountId: account);
    }
    app.platform.haptic();
    Navigator.of(context).pop();
  }

  Future<void> _delete(AppState app) async {
    final old = widget.txn;
    if (old == null) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    app.txns.remove(old.id);
    nav.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(t('budget.deleted')),
        duration: const Duration(seconds: 3),
        persist: false,
        action: SnackBarAction(label: t('common.undo'), onPressed: () => app.txns.save(old)),
      ));
  }

  Future<void> _pickDate() async {
    final d = await pickDate(context, initial: _date);
    if (d != null) setState(() => _date = dateOnly(d));
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final desktop = isDesktopLayout(context);
    final cats = _isFlow ? _categories(app) : const <TxnCategory>[];
    final goals = _isFlow ? const <SavingsGoal>[] : _goals(app);
    if (_isFlow && (_cat == null || !cats.any((x) => x.id == _cat)) && cats.isNotEmpty) _cat = cats.first.id;
    if (!_isFlow && _goal == null && goals.isNotEmpty && widget.txn == null) _goal = goals.first.id;
    final catId = _isFlow ? (_cat ?? (_type == TxnType.income ? 'inc-other' : 'cat-other')) : (widget.txn?.categoryId ?? 'cat-other');
    final shown = _allCats ? cats : cats.take(7).toList();
    final today0 = today();
    final isToday = sameDay(_date, today0);
    final isYesterday = sameDay(_date, today0.subtract(const Duration(days: 1)));
    final lang = app.settings.lang;

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: SlidingTabs(
            expand: true,
            tabs: [for (final x in _types) typeLabel(x)],
            index: _types.indexOf(_type),
            onChanged: (i) => _setType(_types[i]),
          ),
        ),
        if (widget.txn != null) ...[
          const SizedBox(width: Nz.s2),
          NzIconButton(icon: Icons.delete_outline_rounded, color: c.danger, tooltip: t('common.delete'), onTap: () => _delete(app)),
        ],
      ]),
      const SizedBox(height: Nz.s2),
      AmountEntry(controller: _amount, desktop: desktop, autofocus: desktop),
      const SizedBox(height: Nz.s3),
      if (_isFlow)
        AnimatedSize(
          duration: Nz.med,
          curve: Nz.ease,
          alignment: Alignment.topCenter,
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final cat in shown)
              _CatChip(
                label: catLabel(cat),
                icon: cat.icon,
                color: catColor(cat),
                selected: cat.id == _cat,
                onTap: () => setState(() => _cat = cat.id),
              ),
            if (cats.length > 7)
              _CatChip(
                label: _allCats ? t('budget.less') : t('budget.more'),
                icon: _allCats ? 'check' : 'other',
                color: c.textMuted,
                selected: false,
                onTap: () => setState(() => _allCats = !_allCats),
              ),
          ]),
        )
      else if (goals.isEmpty)
        Text(t('budget.noGoalHint'), style: NzText.small.copyWith(color: c.textMuted))
      else
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final g in goals)
            _CatChip(label: g.name, icon: g.icon, color: paletteColor(g.color), selected: g.id == _goal, onTap: () => setState(() => _goal = g.id)),
        ]),
      if (_isFlow && app.activeAccounts.isNotEmpty) ...[
        const SizedBox(height: Nz.s3),
        Text(_type == TxnType.income ? t('budget.money.into') : t('budget.money.from'), style: NzText.smallStrong.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final a in app.activeAccounts)
            _CatChip(label: a.locked ? '${a.name} 🔒' : a.name, icon: a.icon, color: paletteColor(a.color), selected: a.id == _account, onTap: () => setState(() => _account = a.id == _account ? null : a.id)),
        ]),
      ],
      const SizedBox(height: Nz.s3),
      Row(children: [
        _DateChip(label: t('common.today'), selected: isToday, onTap: () => setState(() => _date = today0)),
        const SizedBox(width: 6),
        _DateChip(label: t('common.yesterday'), selected: isYesterday, onTap: () => setState(() => _date = today0.subtract(const Duration(days: 1)))),
        const SizedBox(width: 6),
        _DateChip(label: (isToday || isYesterday) ? t('budget.pickDate') : shortDate(_date, lang), icon: Icons.calendar_today_rounded, selected: !isToday && !isYesterday, onTap: _pickDate),
      ]),
      const SizedBox(height: Nz.s3),
      NzField(controller: _note, hint: t('budget.noteHint'), icon: Icons.notes_rounded),
      const SizedBox(height: Nz.s4),
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _amount,
        builder: (_, v, __) => NzButton(
          label: widget.txn == null ? t('common.save') : t('budget.saveChanges'),
          icon: Icons.check_rounded,
          expand: true,
          onTap: parseAmount(v.text) > 0 ? () => _save(app, catId) : null,
        ),
      ),
    ]);
  }
}

class _CatChip extends StatelessWidget {
  final String label, icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.icon, required this.color, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.fast,
        padding: const EdgeInsets.fromLTRB(8, 7, 12, 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : c.panelAlt,
          borderRadius: BorderRadius.circular(Nz.rPill),
          border: Border.all(color: selected ? color : c.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(NzIcons.of(icon), size: 16, color: selected ? color : c.textMuted),
          const SizedBox(width: 6),
          Text(label, style: NzText.smallStrong.copyWith(color: selected ? c.text : c.textMuted)),
        ]),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const _DateChip({required this.label, required this.selected, required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.pillDone : c.panelAlt,
          borderRadius: BorderRadius.circular(Nz.rPill),
          border: Border.all(color: selected ? Colors.transparent : c.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: selected ? c.pillDoneText : c.textMuted), const SizedBox(width: 6)],
          Text(label, style: NzText.smallStrong.copyWith(color: selected ? c.pillDoneText : c.text)),
        ]),
      ),
    );
  }
}
