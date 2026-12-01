import 'package:flutter/material.dart';

import '../../core/theme/icons.dart';
import '../../core/theme/tokens.dart';

/// Rounded graphite card — the base surface of every screen.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final bool border;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Nz.s4),
    this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color,
    this.radius = Nz.r4,
    this.border = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget body = child;
    if (title != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PanelHeader(title: title!, subtitle: subtitle, trailing: trailing),
          const SizedBox(height: Nz.s3),
          Flexible(fit: FlexFit.loose, child: child),
        ],
      );
    }
    final box = AnimatedContainer(
      duration: Nz.med,
      curve: Nz.ease,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.panel,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: c.border) : null,
      ),
      child: body,
    );
    if (onTap == null) return box;
    return Pressable(onTap: onTap, child: box);
  }
}

class PanelHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const PanelHeader({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: NzText.h3.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: NzText.small.copyWith(color: c.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: Nz.s2), trailing!],
      ],
    );
  }
}

/// Page title block: "Projects" + "7 jobs in post, 3 due this week".
class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  const PageTitle({super.key, required this.title, this.subtitle, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: NzText.h1.copyWith(color: c.text)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: NzText.small.copyWith(color: c.textMuted)),
              ],
            ],
          ),
        ),
        for (final a in actions) ...[const SizedBox(width: Nz.s2), a],
      ],
    );
  }
}

/// Scale-down-on-press wrapper (gives every card a tactile feel).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          duration: Nz.fast,
          curve: Nz.ease,
          scale: _down ? widget.scale : 1,
          child: AnimatedOpacity(
            duration: Nz.fast,
            opacity: _hover && enabled ? 0.92 : 1,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

enum BtnKind { primary, solid, ghost, danger }

/// Pill button. primary = amber, solid = white/black, ghost = outline.
class NzButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool small;
  final bool expand;
  const NzButton({super.key, required this.label, this.icon, this.onTap, this.kind = BtnKind.primary, this.small = false, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final (bg, fg, bd) = switch (kind) {
      BtnKind.primary => (c.accent, const Color(0xFF1A1206), c.accent),
      BtnKind.solid => (c.pillDone, c.pillDoneText, c.pillDone),
      BtnKind.ghost => (Colors.transparent, c.text, c.border),
      BtnKind.danger => (c.danger.withValues(alpha: 0.12), c.danger, c.danger.withValues(alpha: 0.4)),
    };
    final h = small ? 32.0 : 42.0;
    final child = AnimatedContainer(
      duration: Nz.fast,
      height: h,
      padding: EdgeInsets.symmetric(horizontal: small ? 12 : 18),
      decoration: BoxDecoration(
        color: onTap == null ? bg.withValues(alpha: 0.4) : bg,
        borderRadius: BorderRadius.circular(Nz.rPill),
        border: Border.all(color: bd),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: small ? 15 : 17, color: fg), SizedBox(width: small ? 5 : 7)],
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: (small ? NzText.smallStrong : NzText.bodyStrong).copyWith(color: fg))),
        ],
      ),
    );
    return Pressable(onTap: onTap, child: child);
  }
}

/// Round icon button (top bar style).
class NzIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final Color? color;
  final Color? background;
  final int badge;
  const NzIconButton({super.key, required this.icon, this.onTap, this.tooltip, this.size = 36, this.color, this.background, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget w = Pressable(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background ?? c.panelAlt, shape: BoxShape.circle, border: Border.all(color: c.border)),
        child: Icon(icon, size: size * 0.5, color: color ?? c.textMuted),
      ),
    );
    if (badge > 0) {
      w = Stack(clipBehavior: Clip.none, children: [
        w,
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: c.accentDeep, borderRadius: BorderRadius.circular(10)),
            child: Text('$badge', style: NzText.tiny.copyWith(color: Colors.white, fontSize: 9.5)),
          ),
        ),
      ]);
    }
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

/// Small status pill with a dot ("• In progress").
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final IconData? icon;
  const StatusChip({super.key, required this.label, required this.color, this.filled = false, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: filled ? 0.9 : 0.14),
        borderRadius: BorderRadius.circular(Nz.rPill),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null)
          Icon(icon, size: 11, color: filled ? Colors.black : color)
        else
          Container(width: 5, height: 5, decoration: BoxDecoration(color: filled ? Colors.black : color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: NzText.tiny.copyWith(color: filled ? Colors.black : color)),
      ]),
    );
  }
}

/// Quiet meta item: icon + text ("✓ 7/11", "⏱ in 9 days").
class MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const MetaItem({super.key, required this.icon, required this.text, this.color});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color ?? c.textMuted),
      const SizedBox(width: 3),
      Text(text, style: NzText.tiny.copyWith(color: color ?? c.textMuted)),
    ]);
  }
}

/// Colored rounded icon tile (category / habit / project icons).
class IconTile extends StatelessWidget {
  final String iconKey;
  final IconData? icon;
  final Color color;
  final double size;
  const IconTile({super.key, this.iconKey = 'spark', this.icon, required this.color, this.size = 36});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon ?? NzIcons.of(iconKey), size: size * 0.52, color: color),
    );
  }
}

/// Overlapping initials avatars ("DW", "LH", "TH" +1).
class AvatarStack extends StatelessWidget {
  final List<String> labels;
  final int max;
  final double size;
  const AvatarStack({super.key, required this.labels, this.max = 4, this.size = 22});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final shown = labels.take(max).toList();
    final extra = labels.length - shown.length;
    final items = [
      for (var i = 0; i < shown.length; i++)
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: i.isEven ? c.pillDone : c.accent,
            shape: BoxShape.circle,
            border: Border.all(color: c.panel, width: 2),
          ),
          child: Text(shown[i], style: NzText.tiny.copyWith(fontSize: size * 0.36, color: i.isEven ? c.pillDoneText : Colors.black)),
        ),
      if (extra > 0)
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.panelAlt, shape: BoxShape.circle, border: Border.all(color: c.panel, width: 2)),
          child: Text('+$extra', style: NzText.tiny.copyWith(fontSize: size * 0.36, color: c.textMuted)),
        ),
    ];
    return SizedBox(
      height: size,
      width: size + (items.length - 1) * size * 0.62,
      child: Stack(children: [for (var i = 0; i < items.length; i++) Positioned(left: i * size * 0.62, child: items[i])]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.body, this.action});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(Nz.s6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: c.panelAlt, shape: BoxShape.circle, border: Border.all(color: c.border)),
          child: Icon(icon, color: c.textMuted, size: 26),
        ),
        const SizedBox(height: Nz.s3),
        Text(title, style: NzText.h3.copyWith(color: c.text), textAlign: TextAlign.center),
        if (body != null) ...[
          const SizedBox(height: 4),
          Text(body!, style: NzText.small.copyWith(color: c.textMuted), textAlign: TextAlign.center),
        ],
        if (action != null) ...[const SizedBox(height: Nz.s4), action!],
      ]),
    );
  }
}

/// Tween-animated number text (counts up on change).
class AnimatedNumber extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle style;
  final Duration duration;
  const AnimatedNumber({super.key, required this.value, required this.format, required this.style, this.duration = Nz.slow});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: duration,
      curve: Nz.ease,
      builder: (_, v, __) => Text(format(v), style: style),
    );
  }
}

/// Small uppercase label ("WORKSPACE", "STUDIO").
class Overline extends StatelessWidget {
  final String text;
  const Overline(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: NzText.overline.copyWith(color: NzColors.of(context).textFaint));
}

/// Staggered fade/slide-in for list items and dashboard cards.
class FadeIn extends StatelessWidget {
  final Widget child;
  final int index;
  final double offset;
  const FadeIn({super.key, required this.child, this.index = 0, this.offset = 14});
  @override
  Widget build(BuildContext context) {
    final delay = (index * 45).clamp(0, 450);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delay),
      curve: Interval(delay / (380 + delay), 1, curve: Nz.ease),
      builder: (_, v, ch) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * offset), child: ch)),
      child: child,
    );
  }
}

Color paletteColor(int i) => Nz.palette[i.abs() % Nz.palette.length];
