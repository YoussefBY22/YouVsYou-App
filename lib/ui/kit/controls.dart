import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';
import 'basics.dart';

/// Tabs with a sliding pill indicator. The leading edge moves first, the
/// trailing edge follows (same feel as the reference `slidePill` motion).
class SlidingTabs extends StatefulWidget {
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final bool underline; // underline style ("Slate | Timeline") vs pill style ("All | Planning | …")
  final bool expand;
  const SlidingTabs({super.key, required this.tabs, required this.index, required this.onChanged, this.underline = false, this.expand = false});

  @override
  State<SlidingTabs> createState() => _SlidingTabsState();
}

class _SlidingTabsState extends State<SlidingTabs> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
  Rect _from = Rect.zero, _to = Rect.zero;
  final _keys = <GlobalKey>[];
  final _stackKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure(jump: true));
  }

  void _syncKeys() {
    while (_keys.length < widget.tabs.length) {
      _keys.add(GlobalKey());
    }
  }

  @override
  void didUpdateWidget(SlidingTabs old) {
    super.didUpdateWidget(old);
    _syncKeys();
    if (old.index != widget.index || old.tabs.length != widget.tabs.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  Rect? _rectOf(int i) {
    if (i < 0 || i >= _keys.length) return null;
    final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
    final parent = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || parent == null || !box.hasSize) return null;
    final o = box.localToGlobal(Offset.zero, ancestor: parent);
    return o & box.size;
  }

  void _measure({bool jump = false}) {
    if (!mounted) return;
    final r = _rectOf(widget.index);
    if (r == null) return;
    setState(() {
      _from = jump || _to == Rect.zero ? r : _current();
      _to = r;
    });
    if (jump) {
      _ctl.value = 1;
    } else {
      _ctl.forward(from: 0);
    }
  }

  Rect _current() {
    final t = _ctl.value;
    final down = _to.left > _from.left;
    // leading edge: fast (power3.out over 65% of the time), trailing edge: slower in-out
    final lead = Curves.easeOutCubic.transform((t / 0.65).clamp(0, 1));
    final trail = Curves.easeInOutCubic.transform(t);
    double lerp(double a, double b, double x) => a + (b - a) * x;
    final left = lerp(_from.left, _to.left, down ? trail : lead);
    final right = lerp(_from.right, _to.right, down ? lead : trail);
    return Rect.fromLTRB(left, lerp(_from.top, _to.top, trail), right, lerp(_from.bottom, _to.bottom, trail));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final items = [
      for (var i = 0; i < widget.tabs.length; i++)
        _wrapExpand(Pressable(
          scale: 0.95,
          onTap: () => widget.onChanged(i),
          child: Container(
            key: _keys[i],
            padding: widget.underline ? const EdgeInsets.fromLTRB(2, 6, 2, 10) : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            alignment: Alignment.center,
            child: AnimatedDefaultTextStyle(
              duration: Nz.med,
              style: NzText.smallStrong.copyWith(
                color: i == widget.index ? (widget.underline ? c.text : c.pillDoneText) : c.textMuted,
              ),
              child: Text(widget.tabs[i], maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        )),
    ];
    return Container(
      padding: widget.underline ? EdgeInsets.zero : const EdgeInsets.all(3),
      decoration: widget.underline
          ? BoxDecoration(border: Border(bottom: BorderSide(color: c.border)))
          : BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
      child: Stack(
        key: _stackKey,
        children: [
          AnimatedBuilder(
            animation: _ctl,
            builder: (_, __) {
              if (_to == Rect.zero) return const SizedBox.shrink();
              final r = _current();
              if (widget.underline) {
                return Positioned(left: r.left, width: r.width, bottom: 0, height: 2, child: Container(decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(2))));
              }
              return Positioned.fromRect(rect: r, child: Container(decoration: BoxDecoration(color: c.pillDone, borderRadius: BorderRadius.circular(Nz.rPill))));
            },
          ),
          Row(mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min, children: [
            for (var i = 0; i < items.length; i++) ...[if (i > 0 && widget.underline) const SizedBox(width: 18), items[i]],
          ]),
        ],
      ),
    );
  }

  Widget _wrapExpand(Widget w) => widget.expand ? Expanded(child: w) : w;
}

/// Horizontal choice chips (single select).
class ChoiceRow<T> extends StatelessWidget {
  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final IconData? Function(T)? icon;
  final Color Function(T)? color;
  final ValueChanged<T> onSelect;
  final bool wrap;
  const ChoiceRow({super.key, required this.values, required this.selected, required this.label, required this.onSelect, this.icon, this.color, this.wrap = true});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final chips = [
      for (final v in values)
        Pressable(
          onTap: () => onSelect(v),
          child: AnimatedContainer(
            duration: Nz.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: v == selected ? (color?.call(v) ?? c.pillDone) : c.panelAlt,
              borderRadius: BorderRadius.circular(Nz.rPill),
              border: Border.all(color: v == selected ? Colors.transparent : c.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon?.call(v) != null) ...[
                Icon(icon!(v), size: 15, color: v == selected ? _on(color?.call(v), c) : c.textMuted),
                const SizedBox(width: 6),
              ],
              Text(label(v), style: NzText.smallStrong.copyWith(color: v == selected ? _on(color?.call(v), c) : c.text)),
            ]),
          ),
        ),
    ];
    if (wrap) return Wrap(spacing: 6, runSpacing: 6, children: chips);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [for (final ch in chips) Padding(padding: const EdgeInsets.only(right: 6), child: ch)]),
    );
  }
}

/// Readable text colour on a selected chip.
Color _on(Color? chip, NzColors c) => chip == null ? c.pillDoneText : (chip.computeLuminance() > 0.35 ? Colors.black : Colors.white);

/// Text field with the app styling.
class NzField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hint;
  final String? label;
  final bool autofocus;
  final int maxLines;
  final TextInputType? keyboard;
  final ValueChanged<String>? onSubmit;
  final ValueChanged<String>? onChanged;
  final IconData? icon;
  final bool obscure;
  final List<TextInputFormatter>? formatters;
  const NzField({super.key, this.controller, this.hint, this.label, this.autofocus = false, this.maxLines = 1, this.keyboard, this.onSubmit, this.onChanged, this.icon, this.obscure = false, this.formatters});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      maxLines: obscure ? 1 : maxLines,
      minLines: 1,
      obscureText: obscure,
      keyboardType: keyboard,
      inputFormatters: formatters,
      onSubmitted: onSubmit,
      onChanged: onChanged,
      style: NzText.body.copyWith(color: c.text),
      cursorColor: c.accent,
      decoration: InputDecoration(
        hintText: hint,
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, size: 18, color: c.textMuted),
      ),
    );
  }
}

/// Labeled settings-style row.
class FieldRow extends StatelessWidget {
  final String label;
  final Widget child;
  final String? hint;
  const FieldRow({super.key, required this.label, required this.child, this.hint});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: NzText.smallStrong.copyWith(color: c.textMuted)),
        if (hint != null) Text(hint!, style: NzText.tiny.copyWith(color: c.textFaint)),
        const SizedBox(height: 6),
        child,
      ]),
    );
  }
}

/// Toggle row.
class SwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  const SwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged, this.icon});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.99,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 18, color: c.textMuted), const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: NzText.bodyStrong.copyWith(color: c.text)),
              if (subtitle != null) Text(subtitle!, style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
          Switch(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}

/// Calculator-style keypad used for fast money entry.
class NumberPad extends StatelessWidget {
  final ValueChanged<String> onKey; // digits, '.', 'del'
  const NumberPad({super.key, required this.onKey});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', 'del'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.1,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      children: [
        for (final k in keys)
          Pressable(
            scale: 0.92,
            onTap: () {
              HapticFeedback.selectionClick();
              onKey(k);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2)),
              child: k == 'del'
                  ? Icon(Icons.backspace_outlined, size: 20, color: c.textMuted)
                  : Text(k, style: NzText.number(22, w: FontWeight.w500).copyWith(color: c.text)),
            ),
          ),
      ],
    );
  }
}

/// Opens content as a bottom sheet on phones and a centered dialog on desktop.
Future<T?> showNzSheet<T>(BuildContext context, {required Widget Function(BuildContext) builder, String? title, double maxWidth = 560}) {
  final wide = MediaQuery.sizeOf(context).width >= 900;
  final c = NzColors.of(context);
  Widget wrap(BuildContext ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: EdgeInsets.fromLTRB(Nz.s5, wide ? Nz.s5 : 0, Nz.s3, Nz.s2),
              child: Row(children: [
                Expanded(child: Text(title, style: NzText.h2.copyWith(color: c.text))),
                if (wide) NzIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(ctx).pop(), size: 32),
              ]),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s2, Nz.s5, Nz.s5),
              child: builder(ctx),
            ),
          ),
        ],
      );
  if (wide) {
    return showDialog<T>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: MediaQuery.sizeOf(ctx).height * 0.85), child: wrap(ctx)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true, // above the floating bottom bar
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.9), child: wrap(ctx)),
    ),
  );
}

/// Enlarged detail pop-up: closes with the X or by tapping outside it.
Future<T?> showDetail<T>(BuildContext context, {required String title, String? subtitle, required Widget Function(BuildContext) builder, double maxWidth = 520}) {
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, _, __) {
      final c = NzColors.of(ctx);
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: MediaQuery.sizeOf(ctx).height * 0.86),
              child: Material(
                color: c.panel,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s4, Nz.s3, Nz.s2),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: NzText.h2.copyWith(color: c.text)),
                          if (subtitle != null) Text(subtitle, style: NzText.small.copyWith(color: c.textMuted)),
                        ]),
                      ),
                      NzIconButton(icon: Icons.close_rounded, size: 36, onTap: () => Navigator.of(ctx).pop()),
                    ]),
                  ),
                  Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s2, Nz.s5, Nz.s5), child: builder(ctx))),
                ]),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, a, __, child) {
      final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return FadeTransition(opacity: curved, child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child));
    },
  );
}

/// Simple confirm dialog.
Future<bool> confirm(BuildContext context, String title, {String? body, String ok = 'Confirm', bool danger = false}) async {
  final c = NzColors.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: NzText.h2.copyWith(color: c.text)),
      content: body == null ? null : Text(body, style: NzText.body.copyWith(color: c.textMuted)),
      actions: [
        NzButton(label: 'Cancel', kind: BtnKind.ghost, small: true, onTap: () => Navigator.pop(ctx, false)),
        NzButton(label: ok, kind: danger ? BtnKind.danger : BtnKind.primary, small: true, onTap: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return r ?? false;
}

/// Date picker themed for the app.
Future<DateTime?> pickDate(BuildContext context, {DateTime? initial}) => showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

Future<TimeOfDay?> pickTime(BuildContext context, {TimeOfDay? initial}) =>
    showTimePicker(context: context, initialTime: initial ?? TimeOfDay.now());

/// Snackbar with an Undo action that still disappears on its own.
void undoToast(BuildContext context, String msg, {required String undo, required VoidCallback onUndo}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 3),
      persist: false,
      action: SnackBarAction(label: undo, onPressed: onUndo),
    ));
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
}
