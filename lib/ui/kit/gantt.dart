import 'package:flutter/material.dart';

import '../../core/i18n/i18n.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/dates.dart';

class GanttRow {
  final String title;
  final String subtitle;
  final DateTime start;
  final DateTime end;
  final double progress; // 0..1
  final Color? color;
  final VoidCallback? onTap;
  const GanttRow({required this.title, this.subtitle = '', required this.start, required this.end, required this.progress, this.color, this.onTap});
}

/// "The slate over time": rows of rounded bars on a weekly axis; the done part
/// is filled (white→amber), the rest is graphite; a % badge sits at the end.
class GanttTimeline extends StatelessWidget {
  final List<GanttRow> rows;
  final double labelWidth;
  final double rowHeight;
  const GanttTimeline({super.key, required this.rows, this.labelWidth = 170, this.rowHeight = 40});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    if (rows.isEmpty) return const SizedBox();
    var from = rows.map((r) => r.start).reduce((a, b) => a.isBefore(b) ? a : b);
    var to = rows.map((r) => r.end).reduce((a, b) => a.isAfter(b) ? a : b);
    from = startOfWeek(from.isAfter(today()) ? today() : from);
    if (to.isBefore(today())) to = today();
    to = startOfWeek(to).add(const Duration(days: 7));
    final totalDays = to.difference(from).inDays.clamp(7, 3650);
    final weeks = (totalDays / 7).ceil();
    final lang = I18n.lang;

    return LayoutBuilder(builder: (context, box) {
      final chartW = (box.maxWidth - labelWidth).clamp(120.0, double.infinity);
      double x(DateTime d) => d.difference(from).inHours / 24 / totalDays * chartW;
      final todayX = x(DateTime.now());
      return Column(children: [
        // axis
        SizedBox(
          height: 26,
          child: Row(children: [
            SizedBox(width: labelWidth, child: Text(t('projects.timeline.project'), style: NzText.tiny.copyWith(color: c.textFaint))),
            Expanded(
              child: Stack(children: [
                for (var w = 0; w < weeks; w++)
                  if (weeks <= 16 || w.isEven)
                    Positioned(
                      left: x(from.add(Duration(days: w * 7))),
                      child: Text(
                        shortDate(from.add(Duration(days: w * 7)), lang),
                        style: NzText.tiny.copyWith(
                          fontSize: 10,
                          color: sameDay(startOfWeek(today()), from.add(Duration(days: w * 7))) ? c.accent : c.textFaint,
                        ),
                      ),
                    ),
              ]),
            ),
          ]),
        ),
        Stack(children: [
          // grid + today marker
          Positioned.fill(
            left: labelWidth,
            child: CustomPaint(painter: _GridPainter(weeks, chartW / weeks, c.border, todayX, c.accent)),
          ),
          Column(children: [
            for (var i = 0; i < rows.length; i++)
              _row(context, c, rows[i], x, chartW, i),
          ]),
        ]),
      ]);
    });
  }

  Widget _row(BuildContext context, NzColors c, GanttRow r, double Function(DateTime) x, double chartW, int i) {
    final left = x(r.start).clamp(0.0, chartW);
    final right = x(r.end.add(const Duration(days: 1))).clamp(0.0, chartW);
    final w = (right - left).clamp(18.0, chartW);
    return InkWell(
      onTap: r.onTap,
      borderRadius: BorderRadius.circular(Nz.r2),
      child: SizedBox(
        height: rowHeight,
        child: Row(children: [
          SizedBox(
            width: labelWidth,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: c.text)),
              if (r.subtitle.isNotEmpty) Text(r.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textFaint)),
            ]),
          ),
          Expanded(
            child: Stack(alignment: Alignment.centerLeft, children: [
              Positioned(
                left: left,
                width: w,
                height: 16,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 500 + i * 60),
                  curve: Nz.ease,
                  builder: (_, t, __) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: t,
                      child: Container(
                        decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(Nz.rPill)),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: r.progress.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: r.progress >= 1
                                  ? LinearGradient(colors: [c.pillDone, c.pillDone])
                                  : LinearGradient(colors: [r.color ?? c.bronze, c.accent]),
                              borderRadius: BorderRadius.circular(Nz.rPill),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (left + w + 6).clamp(0.0, chartW - 34),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(6), border: Border.all(color: c.border)),
                  child: Text('${(r.progress * 100).round()}%', style: NzText.tiny.copyWith(fontSize: 9, color: c.textMuted)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final int weeks;
  final double colW;
  final Color line;
  final double todayX;
  final Color accent;
  _GridPainter(this.weeks, this.colW, this.line, this.todayX, this.accent);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = line.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var w = 0; w <= weeks; w++) {
      canvas.drawLine(Offset(w * colW, 0), Offset(w * colW, size.height), p);
    }
    final a = Paint()
      ..color = accent.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(Offset(todayX, y), Offset(todayX, y + 3), a);
    }
  }

  @override
  bool shouldRepaint(_GridPainter o) => o.todayX != todayX || o.weeks != weeks || o.line != line;
}
