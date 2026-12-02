import '../../../ui/kit/kit.dart';
import 'common.dart';

/// "My money": the real total across accounts (bank, cash, piggy bank…), minus what I owe.
class MoneyPanel extends StatelessWidget {
  const MoneyPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final accounts = app.activeAccounts;
    final debts = app.debts.all.where((d) => !d.settled).toList();
    final inAccounts = accounts.fold(0.0, (s, a) => s + app.accountBalance(a));
    final iOwe = debts.where((d) => d.iOwe).fold(0.0, (s, d) => s + d.remaining);
    final owedToMe = debts.where((d) => !d.iOwe).fold(0.0, (s, d) => s + d.remaining);
    final total = inAccounts - iOwe;
    final negative = total < 0;

    return Panel(
      onTap: () => _showTotalDetail(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Overline(negative ? t('budget.money.netDebt') : t('budget.money.title'))),
          Icon(Icons.open_in_full_rounded, size: 16, color: c.textFaint),
        ]),
        const SizedBox(height: 6),
        AnimatedNumber(value: total, format: (v) => fmt(context, v), style: NzText.number(38).copyWith(color: negative ? c.danger : c.text)),
        Text(
          accounts.isEmpty ? t('budget.money.emptyHint') : (iOwe > 0 ? t('budget.money.afterDebts', {'v': fmt(context, iOwe)}) : t('budget.money.hint')),
          style: NzText.small.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: Nz.s3),
        if (accounts.isEmpty)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (key, icon, locked) in const [('bank', 'wallet', false), ('cash', 'other', false), ('piggy', 'piggy', false), ('vault', 'home', true)])
              _Chip(label: t('budget.money.preset.$key'), icon: icon, onTap: () => showAccountEditor(context, presetName: t('budget.money.preset.$key'), presetIcon: icon, presetLocked: locked)),
          ])
        else
          for (final a in accounts) _AccountRow(account: a),
        if (debts.isNotEmpty || owedToMe > 0) ...[
          const SizedBox(height: 6),
          for (final d in debts) _DebtRow(debt: d),
        ],
        const SizedBox(height: Nz.s2),
        Row(children: [
          Expanded(child: NzButton(label: t('budget.money.addAccount'), icon: Icons.add_rounded, small: true, kind: BtnKind.ghost, expand: true, onTap: () => showAccountEditor(context))),
          const SizedBox(width: 8),
          Expanded(child: NzButton(label: t('budget.debt.add'), icon: Icons.handshake_outlined, small: true, kind: BtnKind.ghost, expand: true, onTap: () => showDebtEditor(context))),
        ]),
      ]),
    );
  }

  void _showTotalDetail(BuildContext context) {
    showDetail<void>(context, title: t('budget.money.title'), builder: (ctx) {
      final c = NzColors.of(ctx);
      final app = context.app;
      final accounts = app.activeAccounts;
      final debts = app.debts.all.where((d) => !d.settled).toList();
      final reserved = app.savings.all.where((g) => !g.archived).fold(0.0, (s, g) => s + savedFor(app.txns.all, g.id));
      final locked = accounts.where((a) => a.locked).fold(0.0, (s, a) => s + app.accountBalance(a));
      final inAccounts = accounts.fold(0.0, (s, a) => s + app.accountBalance(a));
      final iOwe = debts.where((d) => d.iOwe).fold(0.0, (s, d) => s + d.remaining);
      final owed = debts.where((d) => !d.iOwe).fold(0.0, (s, d) => s + d.remaining);
      Widget line(String l, double v, {Color? color, bool bold = false}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(child: Text(l, style: (bold ? NzText.bodyStrong : NzText.body).copyWith(color: c.text))),
              Text(fmt(ctx, v), style: NzText.number(16).copyWith(color: color ?? c.text)),
            ]),
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        line(t('budget.money.inAccounts'), inAccounts),
        line(t('budget.debt.iOweTotal'), -iOwe, color: iOwe > 0 ? c.danger : null),
        Divider(color: c.border),
        line(t('budget.money.total'), inAccounts - iOwe, bold: true, color: inAccounts - iOwe < 0 ? c.danger : null),
        const SizedBox(height: 8),
        line(t('budget.debt.owedTotal'), owed, color: c.success),
        line(t('budget.money.locked'), locked),
        line(t('budget.money.reserved'), reserved, color: c.info),
        const SizedBox(height: 8),
        Text(t('budget.money.explain'), style: NzText.small.copyWith(color: c.textMuted)),
      ]);
    });
  }
}

class _Chip extends StatelessWidget {
  final String label, icon;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 7, 12, 7),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.add_rounded, size: 15, color: c.accent),
          const SizedBox(width: 4),
          Text(label, style: NzText.smallStrong.copyWith(color: c.text)),
        ]),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final MoneyAccount account;
  const _AccountRow({required this.account});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final bal = app.accountBalance(account);
    return Pressable(
      scale: 0.99,
      onTap: () => showAccountDetail(context, account),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          IconTile(iconKey: account.icon, color: paletteColor(account.color), size: 32),
          const SizedBox(width: 10),
          Expanded(child: Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text))),
          if (account.locked) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.lock_rounded, size: 14, color: c.accent)),
          Text(fmt(context, bal), style: NzText.number(15).copyWith(color: bal < 0 ? c.danger : c.text)),
        ]),
      ),
    );
  }
}

class _DebtRow extends StatelessWidget {
  final Debt debt;
  const _DebtRow({required this.debt});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.99,
      onTap: () => showDebtDetail(context, debt),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          IconTile(icon: debt.iOwe ? Icons.call_made_rounded : Icons.call_received_rounded, color: debt.iOwe ? c.danger : c.success, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(debt.person, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text)),
              Text(debt.iOwe ? t('budget.debt.iOwe') : t('budget.debt.owesMe'), style: NzText.tiny.copyWith(color: c.textMuted)),
            ]),
          ),
          Text(fmt(context, debt.iOwe ? -debt.remaining : debt.remaining), style: NzText.number(15).copyWith(color: debt.iOwe ? c.danger : c.success)),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Accounts ─────────────────────────────

Future<void> showAccountDetail(BuildContext context, MoneyAccount a) {
  return showDetail<void>(context, title: a.name, subtitle: a.locked ? t('budget.money.lockedHint') : null, builder: (ctx) {
    return StatefulBuilder(builder: (ctx, set) {
      final c = NzColors.of(ctx);
      final app = context.app;
      final lang = app.settings.lang;
      final bal = app.accountBalance(a);
      final history = <(DateTime, double, String)>[
        for (final m in a.moves) MoneyAccount.parseMove(m),
        for (final x in app.txns.all.where((x) => x.accountId == a.id && (x.type == TxnType.income || x.type == TxnType.expense)))
          (x.date, x.type == TxnType.income ? x.amount : -x.amount, x.note.isNotEmpty ? x.note : catLabel(app.categoryOf(x.categoryId))),
      ]..sort((x, y) => y.$1.compareTo(x.$1));
      Future<void> move(int sign) async {
        final v = await askAmount(ctx, title: sign > 0 ? t('budget.money.deposit') : t('budget.money.withdraw'));
        if (v == null || v <= 0) return;
        a.moves.add(MoneyAccount.move(DateTime.now(), sign * v, sign > 0 ? t('budget.money.deposit') : t('budget.money.withdraw')));
        app.accounts.save(a);
        set(() {});
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AnimatedNumber(value: bal, format: (v) => fmt(ctx, v), style: NzText.number(36).copyWith(color: bal < 0 ? c.danger : c.text)),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Expanded(child: NzButton(label: t('budget.money.deposit'), icon: Icons.add_rounded, small: true, expand: true, onTap: () => move(1))),
          const SizedBox(width: 8),
          Expanded(child: NzButton(label: t('budget.money.withdraw'), icon: Icons.remove_rounded, small: true, kind: BtnKind.ghost, expand: true, onTap: () => move(-1))),
        ]),
        const SizedBox(height: 8),
        NzButton(
          label: t('budget.money.correct'),
          icon: Icons.tune_rounded,
          small: true,
          kind: BtnKind.ghost,
          expand: true,
          onTap: () async {
            final v = await askAmount(ctx, title: t('budget.money.correct'), initial: bal < 0 ? 0 : bal, allowZero: true);
            if (v == null) return;
            a.moves.add(MoneyAccount.move(DateTime.now(), v - app.accountBalance(a), t('budget.money.correct')));
            app.accounts.save(a);
            set(() {});
          },
        ),
        const SizedBox(height: Nz.s4),
        Overline(t('budget.money.history')),
        const SizedBox(height: 6),
        if (history.isEmpty) Text(t('budget.money.noHistory'), style: NzText.small.copyWith(color: c.textMuted)),
        for (final h in history.take(30))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 62, child: Text(shortDate(h.$1, lang), style: NzText.tiny.copyWith(color: c.textFaint))),
              Expanded(child: Text(h.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.text))),
              Text(fmt(ctx, h.$2, sign: true), style: NzText.smallStrong.copyWith(color: h.$2 < 0 ? c.text : c.success)),
            ]),
          ),
        const SizedBox(height: Nz.s3),
        NzButton(
          label: t('common.edit'),
          icon: Icons.edit_rounded,
          small: true,
          kind: BtnKind.ghost,
          expand: true,
          onTap: () {
            Navigator.pop(ctx);
            showAccountEditor(context, account: a);
          },
        ),
      ]);
    });
  });
}

Future<void> showAccountEditor(BuildContext context, {MoneyAccount? account, String? presetName, String? presetIcon, bool presetLocked = false}) {
  return showNzSheet<void>(
    context,
    title: account == null ? t('budget.money.addAccount') : t('common.edit'),
    builder: (ctx) => _AccountForm(account: account, presetName: presetName, presetIcon: presetIcon, presetLocked: presetLocked),
  );
}

class _AccountForm extends StatefulWidget {
  final MoneyAccount? account;
  final String? presetName, presetIcon;
  final bool presetLocked;
  const _AccountForm({this.account, this.presetName, this.presetIcon, this.presetLocked = false});
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  late final _name = TextEditingController(text: widget.account?.name ?? widget.presetName ?? '');
  final _start = TextEditingController();
  late String _icon = widget.account?.icon ?? widget.presetIcon ?? 'wallet';
  late int _color = widget.account?.color ?? 3;
  late bool _locked = widget.account?.locked ?? widget.presetLocked;

  @override
  void dispose() {
    _name.dispose();
    _start.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final app = context.appRead;
    final a = widget.account ?? MoneyAccount(id: newId(), name: name, order: DateTime.now().millisecondsSinceEpoch.toDouble());
    a
      ..name = name
      ..icon = _icon
      ..color = _color
      ..locked = _locked;
    final start = double.tryParse(_start.text.replaceAll(',', '.')) ?? 0;
    if (widget.account == null && start != 0) a.moves.add(MoneyAccount.move(DateTime.now(), start, t('budget.money.opening')));
    app.accounts.save(a);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(controller: _name, hint: t('budget.money.namePlaceholder'), autofocus: widget.account == null && widget.presetName == null),
      if (widget.account == null) ...[
        const SizedBox(height: 8),
        FieldRow(label: t('budget.money.opening'), hint: t('budget.money.openingHint'), child: NzField(controller: _start, hint: '0', keyboard: const TextInputType.numberWithOptions(decimal: true))),
      ],
      SwitchRow(title: t('budget.money.lockedTitle'), subtitle: t('budget.money.lockedHint'), value: _locked, icon: Icons.lock_rounded, onChanged: (v) => setState(() => _locked = v)),
      FieldRow(label: t('budget.icon'), child: IconPickerGrid(selected: _icon, color: paletteColor(_color), keys: const ['wallet', 'piggy', 'home', 'other', 'invest', 'star', 'salary', 'bolt'], onSelect: (k) => setState(() => _icon = k))),
      FieldRow(label: t('budget.color'), child: ColorPickerRow(selected: _color, onSelect: (i) => setState(() => _color = i))),
      const SizedBox(height: Nz.s3),
      Row(children: [
        if (widget.account != null) ...[
          NzButton(
            label: t('budget.archive'),
            icon: Icons.archive_outlined,
            kind: BtnKind.ghost,
            onTap: () {
              widget.account!.archived = true;
              context.appRead.accounts.save(widget.account!);
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 8),
        ],
        Expanded(child: NzButton(label: t('common.save'), expand: true, onTap: _save)),
      ]),
    ]);
  }
}

// ───────────────────────────── Debts ─────────────────────────────

Future<void> showDebtDetail(BuildContext context, Debt d) {
  return showDetail<void>(context, title: d.person, subtitle: d.iOwe ? t('budget.debt.iOwe') : t('budget.debt.owesMe'), builder: (ctx) {
    return StatefulBuilder(builder: (ctx, set) {
      final c = NzColors.of(ctx);
      final app = context.app;
      final lang = app.settings.lang;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(fmt(ctx, d.remaining), style: NzText.number(34).copyWith(color: d.iOwe ? c.danger : c.success)),
        Text(t('budget.debt.of', {'v': fmt(ctx, d.amount)}), style: NzText.small.copyWith(color: c.textMuted)),
        if (d.due != null) Text(t('budget.debt.due', {'d': '${shortDate(d.due!, lang)} ${d.due!.year}'}), style: NzText.small.copyWith(color: c.textMuted)),
        if (d.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(d.note, style: NzText.body.copyWith(color: c.text))),
        const SizedBox(height: Nz.s3),
        ProgressLine(value: d.amount <= 0 ? 0 : d.paid / d.amount, color: c.success, height: 5),
        const SizedBox(height: Nz.s3),
        if (!d.settled)
          NzButton(
            label: d.iOwe ? t('budget.debt.repay') : t('budget.debt.received'),
            icon: Icons.check_rounded,
            expand: true,
            onTap: () async {
              final v = await askAmount(ctx, title: d.iOwe ? t('budget.debt.repay') : t('budget.debt.received'), initial: d.remaining);
              if (v == null || v <= 0) return;
              d.payments.add('${DateTime.now().toIso8601String()}|$v');
              app.debts.save(d);
              set(() {});
            },
          ),
        const SizedBox(height: Nz.s3),
        for (final p in d.payments.reversed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(shortDate(DateTime.tryParse(p.split('|').first) ?? DateTime.now(), lang), style: NzText.small.copyWith(color: c.textMuted))),
              Text(fmt(ctx, double.tryParse(p.split('|').last) ?? 0), style: NzText.smallStrong.copyWith(color: c.text)),
            ]),
          ),
        const SizedBox(height: Nz.s3),
        Row(children: [
          Expanded(
            child: NzButton(
              label: t('common.delete'),
              kind: BtnKind.ghost,
              small: true,
              expand: true,
              onTap: () {
                app.debts.remove(d.id);
                Navigator.pop(ctx);
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: NzButton(
              label: t('common.edit'),
              kind: BtnKind.ghost,
              small: true,
              expand: true,
              onTap: () {
                Navigator.pop(ctx);
                showDebtEditor(context, debt: d);
              },
            ),
          ),
        ]),
      ]);
    });
  });
}

Future<void> showDebtEditor(BuildContext context, {Debt? debt}) {
  return showNzSheet<void>(context, title: debt == null ? t('budget.debt.add') : t('common.edit'), builder: (ctx) => _DebtForm(debt: debt));
}

class _DebtForm extends StatefulWidget {
  final Debt? debt;
  const _DebtForm({this.debt});
  @override
  State<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends State<_DebtForm> {
  late final _person = TextEditingController(text: widget.debt?.person ?? '');
  late final _amount = TextEditingController(text: widget.debt == null ? '' : widget.debt!.amount.toString());
  late final _note = TextEditingController(text: widget.debt?.note ?? '');
  late bool _iOwe = widget.debt?.iOwe ?? true;
  late DateTime? _due = widget.debt?.due;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.')) ?? 0;
    if (_person.text.trim().isEmpty || amount <= 0) {
      toast(context, t('budget.debt.required'));
      return;
    }
    final d = widget.debt ?? Debt(id: newId(), person: '', amount: 0);
    d
      ..person = _person.text.trim()
      ..amount = amount
      ..iOwe = _iOwe
      ..note = _note.text.trim()
      ..due = _due;
    context.appRead.debts.save(d);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ChoiceRow<bool>(values: const [true, false], selected: _iOwe, label: (v) => v ? t('budget.debt.iOwe') : t('budget.debt.owesMe'), color: (v) => v ? c.danger : c.success, onSelect: (v) => setState(() => _iOwe = v)),
      const SizedBox(height: 8),
      NzField(controller: _person, hint: t('budget.debt.person'), autofocus: widget.debt == null),
      const SizedBox(height: 8),
      NzField(controller: _amount, hint: t('budget.debt.amount'), keyboard: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 8),
      NzField(controller: _note, hint: t('budget.noteHint')),
      const SizedBox(height: 8),
      Row(children: [
        NzButton(
          label: _due == null ? t('budget.debt.addDue') : '${shortDate(_due!, lang)} ${_due!.year}',
          icon: Icons.event_rounded,
          kind: BtnKind.ghost,
          small: true,
          onTap: () async {
            final d = await pickDate(context, initial: _due);
            if (d != null) setState(() => _due = d);
          },
        ),
        if (_due != null) NzIconButton(icon: Icons.close_rounded, size: 30, onTap: () => setState(() => _due = null)),
      ]),
      const SizedBox(height: Nz.s3),
      NzButton(label: t('common.save'), expand: true, onTap: _save),
    ]);
  }
}
