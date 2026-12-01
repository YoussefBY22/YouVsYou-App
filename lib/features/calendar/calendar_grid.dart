import 'dart:async';
import 'dart:math' as math;

import '../../logic/prayer_times.dart';
import '../../ui/kit/kit.dart';
import 'calendar_data.dart';
import 'event_editor.dart';

const kGridStart = 5; // first visible hour
const kGridEnd = 24; // last visible hour (exclusive end of day)
const double kGutter = 44;

double _yOf(DateTime t, DateTime day, double hh) {
  final mins = t.difference(DateTime(day.year, day.month, day.day)).inMinutes;
  return ((mins - kGridStart * 60) / 60 * hh).clamp(0.0, (kGridEnd - kGridStart) * hh);
}

class _Placed {
  final CalItem item;
  final double top, height;
  int lane = 0, lanes = 1;
  _Placed(this.item, this.top, this.height);
}

List<_Placed> _layout(List<CalItem> items, DateTime day, double hh) {
  final placed = <_Placed>[];
  for (final it in items) {
    final top = _yOf(it.start, day, hh);
    var bottom = it.kind == CalKind.task ? top + 22 : _yOf(it.end, day, hh);
    final minH = it.kind == CalKind.task ? 22.0 : 24.0;
    if (bottom - top < minH) bottom = top + minH;
    placed.add(_Placed(it, top, bottom - top));
  }
  placed.sort((a, b) => a.top.compareTo(b.top));
  var cluster = <_Placed>[];
  var clusterEnd = -1.0;
  final laneEnds = <double>[];
  void close() {
    for (final p in cluster) {
      p.lanes = math.max(1, laneEnds.length);
    }
    cluster = [];
    laneEnds.clear();
  }

  for (final p in placed) {
    if (cluster.isNotEmpty && p.top >= clusterEnd) close();
    var lane = laneEnds.indexWhere((e) => e <= p.top);
    if (lane < 0) {
      laneEnds.add(0);
      lane = laneEnds.length - 1;
    }
    laneEnds[lane] = p.top + p.height;
    p.lane = lane;
    cluster.add(p);
    clusterEnd = math.max(clusterEnd, p.top + p.height);
  }
  close();
  return placed;
}

/// Time grid with N day columns (1 = day view, 7 = week view).
class TimeGrid extends StatefulWidget {
  final List<DateTime> days;
  final double hourHeight;
  final bool showSleep;
  final bool header; // weekday/date header above the columns
  final bool scrollSelf; // own vertical scroll (desktop); otherwise sized to content
  final ValueChanged<DateTime> onSlot;
  final ValueChanged<DateTime>? onDayTap;
  const TimeGrid({
    super.key,
    required this.days,
    required this.onSlot,
    this.hourHeight = 56,
    this.showSleep = false,
    this.header = false,
    this.scrollSelf = false,
    this.onDayTap,
  });

  @override
  State<TimeGrid> createState() => _TimeGridState();
}

class _TimeGridState extends State<TimeGrid> {
  final _nowKey = GlobalKey();
  final _scroll = ScrollController();
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _scrollToNow();
  }

  @override
  void didUpdateWidget(TimeGrid old) {
    super.didUpdateWidget(old);
    final a = old.days.map(dayKey).join(), b = widget.days.map(dayKey).join();
    if (a != b) _scrollToNow();
  }

  void _scrollToNow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _nowKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.35, duration: Nz.slow, curve: Nz.ease);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final hh = widget.hourHeight;
    final days = widget.days;
    final data = [for (final d in days) calItemsForDay(app, d, sleep: widget.showSleep)];
    final hasAllDay = data.any((l) => l.any((i) => i.allDay && (i.kind == CalKind.event || i.kind == CalKind.task)));

    final body = SizedBox(
      height: (kGridEnd - kGridStart) * hh,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: kGutter,
          child: Stack(children: [
            for (var h = kGridStart + 1; h < kGridEnd; h++)
              Positioned(
                top: (h - kGridStart) * hh - 7,
                right: 8,
                child: Text('${two(h)}:00', style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 10)),
              ),
          ]),
        ),
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: _DayColumn(
              day: days[i],
              items: data[i],
              hh: hh,
              now: _now,
              nowKey: sameDay(days[i], _now) ? _nowKey : null,
              onSlot: widget.onSlot,
              compact: days.length > 2,
              leftBorder: i > 0,
            ),
          ),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.header)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            const SizedBox(width: kGutter),
            for (final d in days)
              Expanded(
                child: Pressable(
                  onTap: widget.onDayTap == null ? null : () => widget.onDayTap!(d),
                  child: _DayHeader(day: d, lang: app.settings.lang),
                ),
              ),
          ]),
        ),
      if (hasAllDay)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: kGutter, child: Padding(padding: const EdgeInsets.only(right: 8, top: 3), child: Text(t('calendar.allDay'), textAlign: TextAlign.right, style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 10)))),
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(children: [
                    for (final it in data[i].where((x) => x.allDay && (x.kind == CalKind.event || x.kind == CalKind.task)).take(3)) _AllDayPill(item: it),
                  ]),
                ),
              ),
          ]),
        ),
      if (widget.scrollSelf)
        Expanded(child: SingleChildScrollView(controller: _scroll, child: body))
      else
        body,
    ]);
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime day;
  final String lang;
  const _DayHeader({required this.day, required this.lang});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final isToday = sameDay(day, today());
    return Column(children: [
      Text(weekdayName(day.weekday, lang, short: true).toUpperCase(), style: NzText.overline.copyWith(color: isToday ? c.accent : c.textFaint)),
      const SizedBox(height: 4),
      AnimatedContainer(
        duration: Nz.fast,
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: isToday ? c.accentGradient : null),
        child: Text('${day.day}', style: NzText.number(16).copyWith(color: isToday ? const Color(0xFF1A1206) : c.text)),
      ),
    ]);
  }
}

class _AllDayPill extends StatelessWidget {
  final CalItem item;
  const _AllDayPill({required this.item});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = calColor(c, item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Pressable(
        onTap: item.ref is CalEvent ? () => showEventEditor(context, event: item.ref as CalEvent) : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(color: col.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(6)),
          child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.text, decoration: item.done ? TextDecoration.lineThrough : null)),
        ),
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  final DateTime day;
  final List<CalItem> items;
  final double hh;
  final DateTime now;
  final GlobalKey? nowKey;
  final ValueChanged<DateTime> onSlot;
  final bool compact;
  final bool leftBorder;
  const _DayColumn({required this.day, required this.items, required this.hh, required this.now, required this.nowKey, required this.onSlot, required this.compact, required this.leftBorder});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final work = items.where((i) => i.kind == CalKind.work).toList();
    final sleep = items.where((i) => i.kind == CalKind.sleep).toList();
    final prayers = items.where((i) => i.kind == CalKind.prayer).toList();
    final blocks = items.where((i) => (i.kind == CalKind.event || i.kind == CalKind.task || i.kind == CalKind.workout) && !i.allDay).toList();
    final placed = _layout(blocks, day, hh);
    final height = (kGridEnd - kGridStart) * hh;

    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final mins = (d.localPosition.dy / hh * 60 / 30).floor() * 30 + kGridStart * 60;
          onSlot(DateTime(day.year, day.month, day.day).add(Duration(minutes: mins)));
        },
        child: SizedBox(
          height: height,
          child: Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned.fill(child: CustomPaint(painter: _GridPainter(hh, c.border, leftBorder))),
            for (final wk in work)
              Positioned(
                top: _yOf(wk.start, day, hh),
                height: math.max(0, _yOf(wk.end, day, hh) - _yOf(wk.start, day, hh)),
                left: 2,
                right: 2,
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CustomPaint(
                      painter: _HatchPainter(c.textFaint.withValues(alpha: 0.28), c.pillIdle.withValues(alpha: 0.35)),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 4, 0),
                          child: Text('${wk.title} · ${hm(wk.start)}–${hm(wk.end)}', maxLines: 1, overflow: TextOverflow.clip, style: NzText.tiny.copyWith(color: c.textMuted, fontSize: 10)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            for (final s in sleep)
              Positioned(
                top: _yOf(s.start, day, hh),
                height: math.max(0, _yOf(s.end, day, hh) - _yOf(s.start, day, hh)),
                left: 2,
                right: 2,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 4, 4, 0),
                    decoration: BoxDecoration(color: c.info.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10), border: Border.all(color: c.info.withValues(alpha: 0.25))),
                    child: Text(t('calendar.sleep'), style: NzText.tiny.copyWith(color: c.info, fontSize: 10)),
                  ),
                ),
              ),
            for (final p in prayers)
              Positioned(
                top: _yOf(p.start, day, hh) - 6,
                left: 0,
                right: 0,
                height: 12,
                child: IgnorePointer(
                  child: Row(children: [
                    Container(width: 5, height: 5, margin: const EdgeInsets.only(left: 1), decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)),
                    Expanded(child: Container(height: 1, color: c.accent.withValues(alpha: p.ref == PrayerSlot.sunrise ? 0.25 : 0.55))),
                    Padding(
                      padding: const EdgeInsets.only(left: 3, right: 2),
                      child: Text(compact ? p.title : '${p.title} ${hm(p.start)}', style: NzText.tiny.copyWith(color: c.accent, fontSize: 9.5)),
                    ),
                  ]),
                ),
              ),
            for (final p in placed)
              Positioned(
                top: p.top + 1,
                height: p.height - 2,
                left: 3 + (w - 6) * p.lane / p.lanes,
                width: math.max(0.0, (w - 6) / p.lanes - 2),
                child: _Block(item: p.item, height: p.height, compact: compact),
              ),
            if (nowKey != null) ...[
              Positioned(
                top: _yOf(now, day, hh) - 140,
                left: 0,
                child: SizedBox(key: nowKey, width: 1, height: 1),
              ),
              Positioned(
                top: _yOf(now, day, hh) - 1,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle)),
                    Expanded(child: Container(height: 2, color: c.danger)),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      );
    });
  }
}

class _Block extends StatelessWidget {
  final CalItem item;
  final double height;
  final bool compact;
  const _Block({required this.item, required this.height, required this.compact});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = calColor(c, item);
    final isTask = item.kind == CalKind.task;
    final isWorkout = item.kind == CalKind.workout;
    final title = Text(
      item.title,
      maxLines: height > 44 ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: NzText.smallStrong.copyWith(
        fontSize: compact ? 11 : 12,
        color: isWorkout ? const Color(0xFF1A1206) : c.text,
        decoration: item.done ? TextDecoration.lineThrough : null,
      ),
    );
    final content = isTask
        ? Row(children: [
            Icon(item.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 12, color: col),
            const SizedBox(width: 4),
            Expanded(child: title),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              if (isWorkout) ...[const Icon(Icons.fitness_center_rounded, size: 11, color: Color(0xFF1A1206)), const SizedBox(width: 4)],
              Expanded(child: title),
            ]),
            if (height > 40 && !compact)
              Text('${hm(item.start)}–${hm(item.end)}', style: NzText.tiny.copyWith(color: isWorkout ? const Color(0xFF1A1206).withValues(alpha: 0.7) : c.textMuted, fontSize: 10)),
          ]);
    // OverflowBox: very short blocks (22-24px) must clip instead of raising a RenderFlex overflow.
    final inner = Padding(
      padding: EdgeInsets.symmetric(horizontal: isTask ? 6 : 8, vertical: isTask ? 1 : (height < 34 ? 2 : 4)),
      child: ClipRect(child: OverflowBox(alignment: isTask ? Alignment.centerLeft : Alignment.topLeft, minHeight: 0, maxHeight: double.infinity, child: content)),
    );
    // A coloured left edge cannot be a Border (non-uniform border + borderRadius asserts), so it is a strip.
    final child = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isWorkout ? col : (isTask ? c.panelAlt : col.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(isTask ? Nz.rPill : 9),
        border: isTask ? Border.all(color: col.withValues(alpha: 0.6)) : null,
      ),
      child: isTask
          ? inner
          : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(width: 3, color: col), Expanded(child: inner)]),
    );
    return ClipRect(
      child: Pressable(
        scale: 0.98,
        onTap: item.ref is CalEvent ? () => showEventEditor(context, event: item.ref as CalEvent) : null,
        child: child,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final double hh;
  final Color line;
  final bool leftBorder;
  _GridPainter(this.hh, this.line, this.leftBorder);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = line.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    final half = Paint()
      ..color = line.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    for (var h = 0; h <= kGridEnd - kGridStart; h++) {
      final y = h * hh;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      if (h < kGridEnd - kGridStart) canvas.drawLine(Offset(0, y + hh / 2), Offset(size.width, y + hh / 2), half);
    }
    if (leftBorder) canvas.drawLine(Offset.zero, Offset(0, size.height), p);
  }

  @override
  bool shouldRepaint(_GridPainter o) => o.hh != hh || o.line != line || o.leftBorder != leftBorder;
}

class _HatchPainter extends CustomPainter {
  final Color stripe, bg;
  _HatchPainter(this.stripe, this.bg);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final p = Paint()
      ..color = stripe
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_HatchPainter o) => o.stripe != stripe || o.bg != bg;
}
