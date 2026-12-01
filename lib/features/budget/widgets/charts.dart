import 'dart:math' as math;

import '../../../ui/kit/kit.dart';
import 'common.dart';

/// Daily spend bars for a budget period with an average line, tooltips and a
/// tap/hover read-out. Today is highlighted with the accent gradient.
class DailyBars extends StatefulWidget {
  final List<double> values;
  final DateTime start;
  final int? todayIndex;
  final double avg;
  const DailyBars({super.key, required this.values, required this.start, required this.todayIndex, required this.avg});
  @override
  State<DailyBars> createState() => _DailyBarsState();
}

class _DailyBarsState extends State<DailyBars> {
  int? _sel;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final lang = context.app.settings.lang;
    final v = widget.values;
    if (v.isEmpty) return const SizedBox(height: 120);
    final maxV = math.max(v.fold<double>(0, math.max), widget.avg);
    final idx = _sel ?? widget.todayIndex;
    final readout = idx == null || idx >= v.length
        ? ''
        : '${shortDate(widget.start.add(Duration(days: idx)), lang)}  ·  ${fmt(context, v[idx])}';
    const h = 120.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 18, child: Text(readout, style: NzText.smallStrong.copyWith(color: c.text))),
      SizedBox(
        height: h,
        child: LayoutBuilder(builder: (context, box) {
          final n = v.length;
          const gap = 3.0;
          final w = ((box.maxWidth - gap * (n - 1)) / n).clamp(2.0, 30.0);
          return Stack(children: [
            if (widget.avg > 0 && maxV > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: (widget.avg / maxV) * (h - 4),
                child: CustomPaint(size: const Size(double.infinity, 1), painter: _DashPainter(c.textFaint)),
              ),
            Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < n; i++)
                MouseRegion(
                  onEnter: (_) => setState(() => _sel = i),
                  onExit: (_) => setState(() => _sel = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _sel = _sel == i ? null : i),
                    child: SizedBox(
                      width: i == n - 1 ? w : w + gap,
                      height: h,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: maxV == 0 ? 0 : v[i] / maxV),
                          duration: Duration(milliseconds: 380 + i * 12),
                          curve: Nz.ease,
                          builder: (_, f, __) => Container(
                            width: w,
                            height: math.max(3, (h - 4) * f),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Nz.rPill),
                              color: i == _sel ? c.pillDone : (i == widget.todayIndex ? null : (v[i] == 0 ? c.pillIdle.withValues(alpha: 0.6) : c.pillIdle)),
                              gradient: i == widget.todayIndex && i != _sel ? c.accentGradient : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final i in {0, v.length ~/ 2, v.length - 1})
          Text('${widget.start.add(Duration(days: i)).day}', style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 10)),
      ]),
    ]);
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4, size.width), 0), p);
      x += 8;
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.color != color;
}

/// Paired bars per period: expenses (amber for the current one, bronze before) and income.
class CompareBars extends StatelessWidget {
  final List<double> expenses, income;
  final List<String> labels, tips;
  const CompareBars({super.key, required this.expenses, required this.income, required this.labels, required this.tips});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final maxV = [...expenses, ...income].fold<double>(0, math.max);
    const h = 130.0;
    final n = expenses.length;
    return SizedBox(
      height: h + 22,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (var i = 0; i < n; i++)
          Expanded(
            child: Tooltip(
              message: tips[i],
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                SizedBox(
                  height: h,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    _bar(c, maxV == 0 ? 0 : expenses[i] / maxV, h, i == n - 1 ? null : c.bronze, i == n - 1 ? c.accentGradient : null, i),
                    const SizedBox(width: 4),
                    _bar(c, maxV == 0 ? 0 : income[i] / maxV, h, c.pillDone.withValues(alpha: 0.85), null, i),
                  ]),
                ),
                const SizedBox(height: 6),
                Text(i < labels.length ? labels[i] : '', style: NzText.tiny.copyWith(color: i == n - 1 ? c.text : c.textFaint, fontSize: 10.5)),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _bar(NzColors c, double f, double h, Color? color, Gradient? g, int i) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: f),
        duration: Duration(milliseconds: 420 + i * 40),
        curve: Nz.ease,
        builder: (_, x, __) => Container(
          width: 14,
          height: math.max(4, (h - 4) * x),
          decoration: BoxDecoration(color: color, gradient: g, borderRadius: BorderRadius.circular(Nz.rPill)),
        ),
      );
}
