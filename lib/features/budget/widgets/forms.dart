import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';
import 'common.dart';

const goalIconKeys = ['piggy', 'invest', 'wallet', 'home', 'travel', 'gift', 'education', 'phone', 'code', 'heart', 'target', 'star', 'health', 'shopping', 'transport', 'fuel', 'family', 'charity', 'laptop_coffee', 'bolt'];

/// Contribution to a savings goal / investment.
Future<void> contributeTo(BuildContext context, SavingsGoal g) async {
  final app = context.appRead;
  final v = await askAmount(context, title: t('budget.contributeTo', {'name': g.name}), confirmLabel: t('budget.contribute'));
  if (v == null || v <= 0) return;
  app.addTxn(g.isInvestment ? TxnType.investment : TxnType.saving, v, 'cat-other', savingsId: g.id, note: '');
  app.platform.haptic();
  if (context.mounted) toast(context, t('budget.contributed', {'v': money(v, currency: app.settings.currency)}));
}

/// Takes money back out of a goal (e.g. used elsewhere). Booked as a negative contribution.
Future<void> withdrawFrom(BuildContext context, SavingsGoal g, double saved) async {
  final app = context.appRead;
  final v = await askAmount(context, title: t('budget.withdrawFrom', {'name': g.name}), confirmLabel: t('budget.withdraw'));
  if (v == null || v <= 0) return;
  final take = v > saved ? saved : v;
  app.addTxn(g.isInvestment ? TxnType.investment : TxnType.saving, -take, 'cat-other', savingsId: g.id, note: t('budget.withdrawal'));
  app.platform.haptic();
  if (context.mounted) toast(context, t('budget.withdrawn', {'v': money(take, currency: app.settings.currency)}));
}

Future<void> showGoalEditor(BuildContext context, {SavingsGoal? goal, bool investment = false}) {
  return showNzSheet<void>(
    context,
    title: goal == null ? (investment ? t('budget.newInvestment') : t('budget.newGoal')) : t('budget.editGoal'),
    builder: (_) => _GoalForm(goal: goal, investment: investment),
  );
}

class _GoalForm extends StatefulWidget {
  final SavingsGoal? goal;
  final bool investment;
  const _GoalForm({this.goal, required this.investment});
  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late final _name = TextEditingController(text: widget.goal?.name ?? '');
  late final _target = TextEditingController(text: amountText(widget.goal?.target ?? 0));
  late String _icon = widget.goal?.icon ?? (widget.investment ? 'invest' : 'piggy');
  late int _color = widget.goal?.color ?? (widget.investment ? 0 : 4);
  late bool _inv = widget.goal?.isInvestment ?? widget.investment;
  late DateTime? _deadline = widget.goal?.deadline;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.appRead;
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final g = widget.goal ?? SavingsGoal(id: newId(), name: name, target: 0);
    g
      ..name = name
      ..icon = _icon
      ..color = _color
      ..target = parseAmount(_target.text)
      ..deadline = _deadline
      ..isInvestment = _inv;
    app.savings.save(g);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final g = widget.goal;
    final color = paletteColor(_color);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _name, hint: t('budget.goalName'), autofocus: g == null, icon: Icons.flag_rounded),
      const SizedBox(height: Nz.s3),
      if (g == null) ...[
        ChoiceRow<bool>(values: const [false, true], selected: _inv, label: (v) => v ? t('budget.investment') : t('budget.savingsGoal'), onSelect: (v) => setState(() => _inv = v)),
        const SizedBox(height: Nz.s3),
      ],
      FieldRow(
        label: _inv ? t('budget.targetOptional') : t('budget.target'),
        child: NzField(controller: _target, hint: '0', keyboard: const TextInputType.numberWithOptions(decimal: true), icon: Icons.track_changes_rounded),
      ),
      FieldRow(
        label: t('budget.deadline'),
        child: Row(children: [
          NzButton(
            label: _deadline == null ? t('budget.pickDate') : shortDate(_deadline!, app.settings.lang),
            icon: Icons.calendar_today_rounded,
            kind: BtnKind.ghost,
            small: true,
            onTap: () async {
              final d = await pickDate(context, initial: _deadline ?? today().add(const Duration(days: 180)));
              if (d != null) setState(() => _deadline = dateOnly(d));
            },
          ),
          if (_deadline != null) ...[const SizedBox(width: 8), NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => _deadline = null))],
        ]),
      ),
      FieldRow(label: t('budget.icon'), child: IconPickerGrid(selected: _icon, color: color, keys: goalIconKeys, onSelect: (k) => setState(() => _icon = k))),
      FieldRow(label: t('budget.color'), child: ColorPickerRow(selected: _color, onSelect: (i) => setState(() => _color = i))),
      const SizedBox(height: Nz.s3),
      NzButton(label: t('common.save'), icon: Icons.check_rounded, expand: true, onTap: _save),
      if (g != null) ...[
        const SizedBox(height: Nz.s2),
        NzButton(
          label: g.archived ? t('budget.restore') : t('budget.archive'),
          icon: g.archived ? Icons.unarchive_rounded : Icons.archive_outlined,
          kind: BtnKind.ghost,
          expand: true,
          onTap: () {
            g.archived = !g.archived;
            app.savings.save(g);
            Navigator.pop(context);
          },
        ),
        const SizedBox(height: Nz.s2),
        Text(t('budget.archiveHint'), textAlign: TextAlign.center, style: NzText.tiny.copyWith(color: c.textFaint)),
      ],
    ]);
  }
}

// ───────────────────────────── Recurring rule editor ─────────────────────────────

Future<void> showRuleEditor(BuildContext context, {RecurringRule? rule, TxnType type = TxnType.income}) {
  return showNzSheet<void>(
    context,
    title: rule == null ? t('budget.newRule') : t('budget.editRule'),
    builder: (_) => _RuleForm(rule: rule, type: type),
  );
}

class _RuleForm extends StatefulWidget {
  final RecurringRule? rule;
  final TxnType type;
  const _RuleForm({this.rule, required this.type});
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  late final _name = TextEditingController(text: widget.rule?.name ?? '');
  late final _amount = TextEditingController(text: amountText(widget.rule?.amount ?? 0));
  late TxnType _type = widget.rule?.type ?? widget.type;
  late Period _period = widget.rule?.period ?? Period.monthly;
  late int _day = widget.rule?.day ?? (_period == Period.weekly ? 5 : 1);
  String? _cat;

  @override
  void initState() {
    super.initState();
    _cat = widget.rule?.categoryId;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.appRead;
    final amount = parseAmount(_amount.text);
    final cats = _cats(app);
    if (amount <= 0 || cats.isEmpty) return;
    final catId = cats.any((x) => x.id == _cat) ? _cat! : cats.first.id;
    final name = _name.text.trim().isEmpty ? catLabel(app.categoryOf(catId)) : _name.text.trim();
    final r = widget.rule ?? RecurringRule(id: newId(), name: name, amount: amount, categoryId: catId, lastPosted: dayKey(today().subtract(const Duration(days: 1))));
    r
      ..name = name
      ..type = _type
      ..amount = amount
      ..categoryId = catId
      ..period = _period
      ..day = _period == Period.monthly ? _day.clamp(1, 28) : _day.clamp(1, 7);
    app.recurring.save(r);
    // a rule whose day is today posts immediately; past occurrences are never back-filled
    app.postDueRecurring();
    Navigator.pop(context);
  }

  List<TxnCategory> _cats(AppState app) =>
      (app.categories.all.where((x) => x.kind == _type && (!x.archived || x.id == widget.rule?.categoryId)).toList()..sort((a, b) => a.order.compareTo(b.order)));

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final cats = _cats(app);
    if (!cats.any((x) => x.id == _cat) && cats.isNotEmpty) _cat = cats.first.id;
    final lang = app.settings.lang;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _name, hint: t('budget.ruleName'), icon: Icons.autorenew_rounded),
      const SizedBox(height: Nz.s3),
      ChoiceRow<TxnType>(
        values: const [TxnType.income, TxnType.expense],
        selected: _type,
        label: typeLabel,
        onSelect: (v) => setState(() {
          _type = v;
          _cat = null;
        }),
      ),
      FieldRow(label: t('budget.amount'), child: NzField(controller: _amount, hint: '0', keyboard: const TextInputType.numberWithOptions(decimal: true), icon: Icons.payments_rounded)),
      FieldRow(
        label: t('budget.category'),
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final x in cats)
            Pressable(
              onTap: () => setState(() => _cat = x.id),
              child: AnimatedContainer(
                duration: Nz.fast,
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                decoration: BoxDecoration(
                  color: x.id == _cat ? catColor(x).withValues(alpha: 0.18) : c.panelAlt,
                  borderRadius: BorderRadius.circular(Nz.rPill),
                  border: Border.all(color: x.id == _cat ? catColor(x) : c.border),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(NzIcons.of(x.icon), size: 15, color: x.id == _cat ? catColor(x) : c.textMuted),
                  const SizedBox(width: 6),
                  Text(catLabel(x), style: NzText.smallStrong.copyWith(color: x.id == _cat ? c.text : c.textMuted)),
                ]),
              ),
            ),
        ]),
      ),
      FieldRow(
        label: t('budget.repeats'),
        child: ChoiceRow<Period>(
          values: Period.values,
          selected: _period,
          label: (v) => t('budget.period.${v.name}'),
          onSelect: (v) => setState(() {
            _period = v;
            _day = v == Period.weekly ? 5 : 1;
          }),
        ),
      ),
      FieldRow(
        label: _period == Period.weekly ? t('budget.onWeekday') : t('budget.onDay'),
        child: _period == Period.weekly
            ? ChoiceRow<int>(values: const [1, 2, 3, 4, 5, 6, 7], selected: _day, label: (v) => weekdayName(v, lang, short: true), onSelect: (v) => setState(() => _day = v))
            : Wrap(spacing: 6, runSpacing: 6, children: [
                for (var d = 1; d <= 28; d++)
                  Pressable(
                    scale: 0.9,
                    onTap: () => setState(() => _day = d),
                    child: AnimatedContainer(
                      duration: Nz.fast,
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: d == _day ? c.pillDone : c.panelAlt,
                        borderRadius: BorderRadius.circular(Nz.r2),
                        border: Border.all(color: d == _day ? Colors.transparent : c.border),
                      ),
                      child: Text('$d', style: NzText.smallStrong.copyWith(color: d == _day ? c.pillDoneText : c.text)),
                    ),
                  ),
              ]),
      ),
      Text(t('budget.autoPostHint'), style: NzText.small.copyWith(color: c.textMuted)),
      const SizedBox(height: Nz.s4),
      NzButton(label: t('common.save'), icon: Icons.check_rounded, expand: true, onTap: _save),
      if (widget.rule != null) ...[
        const SizedBox(height: Nz.s2),
        NzButton(
          label: t('common.delete'),
          icon: Icons.delete_outline_rounded,
          kind: BtnKind.danger,
          expand: true,
          onTap: () {
            app.recurring.remove(widget.rule!.id);
            Navigator.pop(context);
          },
        ),
      ],
    ]);
  }
}

// ───────────────────────────── Category editor ─────────────────────────────

Future<void> showCategoryEditor(BuildContext context, {TxnCategory? category, TxnType kind = TxnType.expense}) {
  return showNzSheet<void>(
    context,
    title: category == null ? t('budget.newCategory') : t('budget.editCategory'),
    builder: (_) => _CategoryForm(category: category, kind: kind),
  );
}

class _CategoryForm extends StatefulWidget {
  final TxnCategory? category;
  final TxnType kind;
  const _CategoryForm({this.category, required this.kind});
  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category == null ? '' : catLabel(widget.category));
  late String _icon = widget.category?.icon ?? 'tag';
  late int _color = widget.category?.color ?? 3;
  late TxnType _kind = widget.category?.kind ?? widget.kind;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.appRead;
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final cat = widget.category;
    if (cat == null) {
      final maxOrder = app.categories.all.fold<double>(0, (m, x) => x.order > m ? x.order : m);
      app.categories.save(TxnCategory(id: newId(), name: name, icon: _icon, color: _color, kind: _kind, order: maxOrder + 1));
    } else {
      // keep the stored default name for untouched built-ins so they stay translated
      if (name != catLabel(cat)) cat.name = name;
      cat
        ..icon = _icon
        ..color = _color;
      app.categories.save(cat);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cat = widget.category;
    final color = paletteColor(_color);
    final used = cat == null ? 0 : app.txns.all.where((x) => x.categoryId == cat.id).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _name, hint: t('budget.categoryName'), autofocus: cat == null, icon: Icons.sell_rounded),
      const SizedBox(height: Nz.s3),
      if (cat == null) ...[
        ChoiceRow<TxnType>(values: const [TxnType.expense, TxnType.income], selected: _kind, label: typeLabel, onSelect: (v) => setState(() => _kind = v)),
        const SizedBox(height: Nz.s3),
      ],
      FieldRow(label: t('budget.icon'), child: IconPickerGrid(selected: _icon, color: color, onSelect: (k) => setState(() => _icon = k))),
      FieldRow(label: t('budget.color'), child: ColorPickerRow(selected: _color, onSelect: (i) => setState(() => _color = i))),
      const SizedBox(height: Nz.s3),
      NzButton(label: t('common.save'), icon: Icons.check_rounded, expand: true, onTap: _save),
      if (cat != null) ...[
        const SizedBox(height: Nz.s2),
        NzButton(
          label: cat.archived ? t('budget.restore') : t('budget.archive'),
          icon: cat.archived ? Icons.unarchive_rounded : Icons.archive_outlined,
          kind: BtnKind.ghost,
          expand: true,
          onTap: () {
            cat.archived = !cat.archived;
            app.categories.save(cat);
            Navigator.pop(context);
          },
        ),
        if (!isBuiltinCategory(cat.id) && used == 0) ...[
          const SizedBox(height: Nz.s2),
          NzButton(
            label: t('common.delete'),
            icon: Icons.delete_outline_rounded,
            kind: BtnKind.danger,
            expand: true,
            onTap: () {
              app.categories.remove(cat.id);
              Navigator.pop(context);
            },
          ),
        ],
      ],
    ]);
  }
}
