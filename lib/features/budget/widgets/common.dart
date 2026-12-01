import 'package:flutter/services.dart';

import '../../../ui/kit/kit.dart';
import '../budget_logic.dart';

/// Money text in the user's currency.
String fmt(BuildContext context, num v, {bool sign = false, bool compact = false}) =>
    money(v, currency: context.app.settings.currency, sign: sign, compact: compact);

const _builtinNames = {
  'cat-food': 'Food',
  'cat-groceries': 'Groceries',
  'cat-transport': 'Transport',
  'cat-coworking': 'Coworking',
  'cat-hangout': 'Hangout',
  'cat-entertainment': 'Entertainment',
  'cat-sport': 'Sport & Gym',
  'cat-health': 'Health',
  'cat-bills': 'Bills & Phone',
  'cat-shopping': 'Shopping',
  'cat-education': 'Learning',
  'cat-family': 'Family & Gifts',
  'cat-charity': 'Sadaqa',
  'cat-subscriptions': 'Subscriptions',
  'cat-other': 'Other',
  'inc-salary': 'Salary',
  'inc-freelance': 'Freelance',
  'inc-gift': 'Gift',
  'inc-other': 'Other income',
};

bool isBuiltinCategory(String id) => _builtinNames.containsKey(id);

/// Display name (built-ins are translated unless the user renamed them).
String catLabel(TxnCategory? c) {
  if (c == null) return t('budget.uncategorized');
  if (_builtinNames[c.id] == c.name) return t('budget.cat.${c.id}');
  return c.name;
}

Color catColor(TxnCategory? c) => paletteColor(c?.color ?? 9);

String typeLabel(TxnType type) => t('budget.type.${type.name}');

Color typeColor(NzColors c, TxnType type) => switch (type) {
      TxnType.expense => c.text,
      TxnType.income => c.success,
      TxnType.saving => c.info,
      TxnType.investment => c.accent,
    };

/// "−12.5 DT" for expense, "+300 DT" for income, plain for saving/investment.
String txnAmountText(BuildContext context, Txn x) => switch (x.type) {
      TxnType.expense => fmt(context, -x.amount),
      TxnType.income => fmt(context, x.amount, sign: true),
      _ => fmt(context, x.amount),
    };

/// Small muted uppercase section label with an optional trailing widget.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
        child: Row(children: [Expanded(child: Overline(text)), if (trailing != null) trailing!]),
      );
}

/// Big amount display + keypad bound to a [TextEditingController].
/// On desktop the display is a real text field (keyboard friendly) and the pad is still shown.
class AmountEntry extends StatelessWidget {
  final TextEditingController controller;
  final bool desktop;
  final bool autofocus;
  final bool showPad;
  const AmountEntry({super.key, required this.controller, required this.desktop, this.autofocus = false, this.showPad = true});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final sym = currencySymbol(context.app.settings.currency);
    final style = NzText.number(48).copyWith(color: c.text);
    final display = desktop
        ? IntrinsicWidth(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 90, maxWidth: 300),
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                textAlign: TextAlign.center,
                style: style,
                cursorColor: c.accent,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: style.copyWith(color: c.textFaint),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          )
        : ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => AnimatedDefaultTextStyle(
              duration: Nz.fast,
              style: style.copyWith(color: v.text.isEmpty ? c.textFaint : c.text),
              child: Text(v.text.isEmpty ? '0' : v.text),
            ),
          );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          display,
          const SizedBox(width: 8),
          Text(sym, style: NzText.h2.copyWith(color: c.textMuted)),
        ]),
      ),
      if (showPad)
        NumberPad(onKey: (k) {
          final next = applyAmountKey(controller.text.replaceAll(',', '.'), k);
          controller.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: next.length));
        }),
    ]);
  }
}

/// Asks for one amount (contribution, budget…). Returns null when dismissed.
Future<double?> askAmount(BuildContext context, {required String title, double initial = 0, String? confirmLabel, bool allowZero = false}) {
  return showNzSheet<double>(
    context,
    title: title,
    maxWidth: 420,
    builder: (ctx) => _AskAmount(initial: initial, confirmLabel: confirmLabel ?? t('common.save'), allowZero: allowZero),
  );
}

class _AskAmount extends StatefulWidget {
  final double initial;
  final String confirmLabel;
  final bool allowZero;
  const _AskAmount({required this.initial, required this.confirmLabel, required this.allowZero});
  @override
  State<_AskAmount> createState() => _AskAmountState();
}

class _AskAmountState extends State<_AskAmount> {
  late final TextEditingController _ctl = TextEditingController(text: amountText(widget.initial));
  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AmountEntry(controller: _ctl, desktop: isDesktopLayout(context), autofocus: true),
      const SizedBox(height: Nz.s3),
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _ctl,
        builder: (_, v, __) {
          final a = parseAmount(v.text);
          final ok = widget.allowZero ? v.text.isNotEmpty : a > 0;
          return NzButton(label: widget.confirmLabel, icon: Icons.check_rounded, expand: true, onTap: ok ? () => Navigator.pop(context, a) : null);
        },
      ),
    ]);
  }
}

/// Grid of selectable icons from the app icon set.
class IconPickerGrid extends StatelessWidget {
  final String selected;
  final Color color;
  final ValueChanged<String> onSelect;
  final List<String>? keys;
  const IconPickerGrid({super.key, required this.selected, required this.color, required this.onSelect, this.keys});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final k in keys ?? NzIcons.all.keys)
        Pressable(
          scale: 0.9,
          onTap: () => onSelect(k),
          child: AnimatedContainer(
            duration: Nz.fast,
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: k == selected ? color.withValues(alpha: 0.22) : c.panelAlt,
              borderRadius: BorderRadius.circular(Nz.r2),
              border: Border.all(color: k == selected ? color : c.border),
            ),
            child: Icon(NzIcons.of(k), size: 19, color: k == selected ? color : c.textMuted),
          ),
        ),
    ]);
  }
}

/// Row of palette swatches (index into [Nz.palette]).
class ColorPickerRow extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const ColorPickerRow({super.key, required this.selected, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (var i = 0; i < Nz.palette.length; i++)
        Pressable(
          scale: 0.88,
          onTap: () => onSelect(i),
          child: AnimatedContainer(
            duration: Nz.fast,
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Nz.palette[i],
              shape: BoxShape.circle,
              border: Border.all(color: i == selected ? c.text : Colors.transparent, width: 2),
            ),
            child: i == selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.black) : null,
          ),
        ),
    ]);
  }
}
