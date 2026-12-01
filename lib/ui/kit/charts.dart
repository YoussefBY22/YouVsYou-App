import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// One segment of a [PillBar].
class PillSeg {
  final double value;
  final PillTone tone;
  final String? label; // shown inside the pill if it fits
  const PillSeg(this.value, this.tone, {this.label});
}

enum PillTone { done, moving, waiting, accent }

/// The signature "Where the work stands" bar: separate rounded pills whose
/// widths are proportional to their values, each labelled with its count.
class PillBar extends StatelessWidget {
  final List<PillSeg> segments;
  final double height;
  final double gap;
  const PillBar({super.key, required this.segments, this.height = 30, this.gap = 5});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    return LayoutBuilder(builder: (context, box) {
      final visible = segments.where((s) => s.value > 0).toList();
      if (total <= 0 || visible.isEmpty) {
        return Container(height: height, decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(Nz.rPill)));
      }
      final avail = math.max(0.0, (box.hasBoundedWidth ? box.maxWidth : 300.0) - gap * (visible.length - 1));
      // minimum pill width so a label always fits
      final minW = height * 1.25;
      final raw = visible.map((s) => s.value / total * avail).toList();
      final deficit = raw.fold<double>(0, (a, w) => a + (w < minW ? minW - w : 0));
      final bigSum = raw.where((w) => w >= minW).fold<double>(0, (a, w) => a + w);
      var widths = raw.map((w) => w < minW ? minW : (bigSum == 0 ? w : w - deficit * (w / bigSum))).toList();
      final wSum = widths.fold<double>(0, (a, w) => a + w);
      if (wSum > avail && wSum > 0) widths = widths.map((w) => w * avail / wSum).toList();
      return Row(children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: widths[i].clamp(0.0, avail).toDouble()),
            duration: Nz.slow,
            curve: Nz.ease,
            builder: (_, w, __) => _pill(c, visible[i], w),
          ),
        ],
      ]);
    });
  }

  Widget _pill(NzColors c, PillSeg s, double w) {
    final (bg, fg) = switch (s.tone) {
      PillTone.done => (c.pillDone, c.pillDoneText),
      PillTone.moving => (c.bronze, Colors.white),
      PillTone.accent => (c.accent, Colors.black),
      PillTone.waiting => (c.pillIdle, c.textMuted),
    };
    return Container(
      width: w,
      height: height,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Nz.rPill),
        gradient: s.tone == PillTone.moving
            ? LinearGradient(colors: [c.bronze, Color.lerp(c.bronze, c.accent, 0.35)!])
            : null,
      ),
      child: w > 26
          ? Text(s.label ?? s.value.round().toString(), maxLines: 1, overflow: TextOverflow.clip, style: NzText.tiny.copyWith(color: fg, fontSize: 10.5))
          : null,
    );
  }
}

/// Thin progress line (budget used, project progress inside cards).
class ProgressLine extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final Color? color;
  final Gradient? gradient;
  const ProgressLine({super.key, required this.value, this.height = 4, this.color, this.gradient});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(Nz.rPill)),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: Nz.slow,
        curve: Nz.ease,
        builder: (_, x, __) => FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: x,
          child: Container(
            decoration: BoxDecoration(
              color: color ?? c.accent,
              gradient: color == null ? (gradient ?? c.accentGradient) : null,
              borderRadius: BorderRadius.circular(Nz.rPill),
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular progress ring with centered label ("87%").
class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final Widget? center;
  final Color? color;
  final bool showPercent;
  const ProgressRing({super.key, required this.value, this.size = 44, this.stroke = 4, this.center, this.color, this.showPercent = true});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: Nz.slow,
      curve: Nz.ease,
      builder: (_, x, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(x, stroke, c.pillIdle, color, c.accent, c.accentDeep, v >= 1 ? c.pillDone : null),
          child: Center(
            child: center ??
                (showPercent
                    ? Text('${(x * 100).round()}%', style: NzText.tiny.copyWith(color: c.text, fontSize: size * 0.22))
                    : null),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v, stroke;
  final Color track;
  final Color? solid;
  final Color a, b;
  final Color? full;
  _RingPainter(this.v, this.stroke, this.track, this.solid, this.a, this.b, this.full);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    if (v <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    if (full != null && solid == null) {
      p.color = full!;
    } else if (solid != null) {
      p.color = solid!;
    } else {
      p.shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [a, b, a],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(r);
    }
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.track != track || o.solid != solid || o.full != full;
}

/// Multi-segment donut (task status: up next / in progress / review / done).
class Donut extends StatelessWidget {
  final List<(double, Color)> parts;
  final double size;
  final double stroke;
  final Widget? center;
  const Donut({super.key, required this.parts, this.size = 120, this.stroke = 12, this.center});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Nz.slow,
      curve: Nz.ease,
      builder: (_, t, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DonutPainter(parts, stroke, c.pillIdle, t), child: Center(child: center)),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(double, Color)> parts;
  final double stroke;
  final Color track;
  final double t;
  _DonutPainter(this.parts, this.stroke, this.track, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    final total = parts.fold<double>(0, (s, p) => s + p.$1);
    if (total <= 0) return;
    const gapRad = 0.09;
    var start = -math.pi / 2;
    for (final (v, col) in parts) {
      if (v <= 0) continue;
      final sweep = (v / total) * math.pi * 2 * t;
      canvas.drawArc(
        r,
        start + gapRad / 2,
        math.max(0.001, sweep - gapRad),
        false,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter o) => o.t != t || o.parts != parts;
}

/// Rounded vertical bars (daily spend, workout minutes…). Highlight index in accent.
class BarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final int? highlight;
  final double height;
  final String Function(double)? valueLabel;
  final Color? barColor;
  const BarChart({super.key, required this.values, this.labels = const [], this.highlight, this.height = 140, this.valueLabel, this.barColor});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final maxV = values.fold<double>(0, math.max);
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final n = values.length;
        if (n == 0) return const SizedBox();
        final gap = n > 20 ? 3.0 : 8.0;
        final w = ((box.maxWidth - gap * (n - 1)) / n).clamp(2.0, 46.0);
        final labelH = labels.isEmpty ? 0.0 : 18.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < n; i++)
              Tooltip(
                message: valueLabel?.call(values[i]) ?? values[i].toStringAsFixed(0),
                child: SizedBox(width: w, child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: maxV == 0 ? 0 : values[i] / maxV),
                    duration: Duration(milliseconds: 420 + i * 18),
                    curve: Nz.ease,
                    builder: (_, f, __) => Container(
                      width: w,
                      height: math.max(4, (box.maxHeight - labelH - 4) * f),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Nz.rPill),
                        color: i == highlight ? null : (barColor ?? c.pillIdle),
                        gradient: i == highlight ? c.accentGradient : null,
                      ),
                    ),
                  ),
                  if (labels.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 14,
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(i < labels.length ? labels[i] : '', maxLines: 1, style: NzText.tiny.copyWith(color: i == highlight ? c.text : c.textFaint, fontSize: 10))),
                    ),
                  ],
                ])),
              ),
          ],
        );
      }),
    );
  }
}

/// Smooth line with soft dots — "Studio pulse" style.
class LineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double height;
  final double? target; // dashed reference line
  final String Function(double)? fmt;
  const LineChart({super.key, required this.values, this.labels = const [], this.height = 120, this.target, this.fmt});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Nz.slow,
      curve: Nz.ease,
      builder: (_, t, __) => SizedBox(
        height: height,
        child: CustomPaint(
          size: Size.infinite,
          painter: _LinePainter(values, labels, t, c, target, fmt),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> v;
  final List<String> labels;
  final double t;
  final NzColors c;
  final double? target;
  final String Function(double)? fmt;
  _LinePainter(this.v, this.labels, this.t, this.c, this.target, this.fmt);

  @override
  void paint(Canvas canvas, Size size) {
    if (v.isEmpty) return;
    final labelH = labels.isEmpty ? 0.0 : 16.0;
    final h = size.height - labelH - 18;
    final maxV = math.max(v.reduce(math.max), target ?? 0) * 1.12;
    final minV = 0.0;
    final dx = v.length == 1 ? 0.0 : size.width / (v.length - 1);
    Offset pt(int i) => Offset(v.length == 1 ? size.width / 2 : i * dx, 18 + h - (maxV == minV ? 0 : (v[i] - minV) / (maxV - minV) * h * t));

    if (target != null && maxV > 0) {
      final y = 18 + h - target! / maxV * h;
      final dash = Paint()
        ..color = c.textFaint
        ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), dash);
      }
    }
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      final p0 = pt(i - 1), p1 = pt(i);
      final cx = (p0.dx + p1.dx) / 2;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }
    final fill = Path.from(path)
      ..lineTo(pt(v.length - 1).dx, 18 + h)
      ..lineTo(pt(0).dx, 18 + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.accent.withValues(alpha: 0.22), c.accent.withValues(alpha: 0)])
            .createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(path, Paint()
      ..color = c.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round);
    for (var i = 0; i < v.length; i++) {
      final p = pt(i);
      canvas.drawCircle(p, 4.5, Paint()..color = c.panel);
      canvas.drawCircle(p, 3, Paint()..color = i == v.length - 1 ? c.accent : c.pillDone);
      if (fmt != null && v.length <= 8) {
        final tp = TextPainter(text: TextSpan(text: fmt!(v[i]), style: NzText.tiny.copyWith(color: c.textMuted, fontSize: 9.5)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((p.dx - tp.width / 2).clamp(0, size.width - tp.width), p.dy - 16));
      }
    }
    if (labels.isNotEmpty) {
      for (var i = 0; i < labels.length && i < v.length; i++) {
        final tp = TextPainter(text: TextSpan(text: labels[i], style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 10)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((pt(i).dx - tp.width / 2).clamp(0, size.width - tp.width), size.height - 13));
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.t != t || o.v != v || o.c != c;
}

/// GitHub-style contribution grid. [cells] are 0..1 intensities (null = not applicable).
class HeatGrid extends StatelessWidget {
  final List<double?> cells;
  final int rows;
  final double cell;
  final double gap;
  final Color? color;
  const HeatGrid({super.key, required this.cells, this.rows = 7, this.cell = 12, this.gap = 3, this.color});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final cols = (cells.length / rows).ceil();
    return SizedBox(
      height: math.max(0, rows * (cell + gap) - gap),
      width: math.max(0, cols * (cell + gap) - gap),
      child: CustomPaint(painter: _HeatPainter(cells, rows, cell, gap, color ?? c.accent, c.pillIdle)),
    );
  }
}

class _HeatPainter extends CustomPainter {
  final List<double?> cells;
  final int rows;
  final double cell, gap;
  final Color on, off;
  _HeatPainter(this.cells, this.rows, this.cell, this.gap, this.on, this.off);
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < cells.length; i++) {
      final col = i ~/ rows, row = i % rows;
      final v = cells[i];
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(col * (cell + gap), row * (cell + gap), cell, cell), Radius.circular(cell * 0.3));
      final color = v == null ? off.withValues(alpha: 0.35) : (v <= 0 ? off : Color.lerp(on.withValues(alpha: 0.25), on, v.clamp(0, 1))!);
      canvas.drawRRect(r, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_HeatPainter o) => o.cells != cells || o.on != on;
}
