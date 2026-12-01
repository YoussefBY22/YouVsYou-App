import '../../ui/kit/kit.dart';
import 'rival_period.dart';
import 'rival_widgets.dart';

/// Tab 4 — compare yourself with yourself over two periods you choose.
class CompareTab extends StatefulWidget {
  final bool wide;
  const CompareTab({super.key, required this.wide});
  @override
  State<CompareTab> createState() => _CompareTabState();
}

class _CompareTabState extends State<CompareTab> {
  int _preset = 0;
  DateTimeRange? _a, _b;

  (DateTimeRange, DateTimeRange) _ranges() {
    final n = today();
    switch (_preset) {
      case 0:
        final a = DateTimeRange(start: startOfWeek(n), end: n);
        final len = a.duration.inDays;
        final bs = a.start.subtract(const Duration(days: 7));
        return (a, DateTimeRange(start: bs, end: addDays(bs, len)));
      case 1:
        final a = DateTimeRange(start: startOfMonth(n), end: n);
        final bs = DateTime(n.year, n.month - 1, 1);
        final be = addDays(bs, n.day - 1);
        final cap = endOfMonth(bs);
        return (a, DateTimeRange(start: bs, end: be.isAfter(cap) ? cap : be));
      case 2:
        return (
          DateTimeRange(start: n.subtract(const Duration(days: 29)), end: n),
          DateTimeRange(start: n.subtract(const Duration(days: 59)), end: n.subtract(const Duration(days: 30))),
        );
      default:
        return (
          _a ?? DateTimeRange(start: n.subtract(const Duration(days: 6)), end: n),
          _b ?? DateTimeRange(start: n.subtract(const Duration(days: 13)), end: n.subtract(const Duration(days: 7))),
        );
    }
  }

  Future<void> _pick(bool a) async {
    final (ra, rb) = _ranges();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: a ? ra : rb,
    );
    if (r == null) return;
    setState(() {
      _a = a ? r : ra;
      _b = a ? rb : r;
      _preset = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final lang = app.settings.lang;
    final (ra, rb) = _ranges();
    final a = periodStats(app, ra.start, ra.end);
    final b = periodStats(app, rb.start, rb.end);
    String range(DateTimeRange r) => '${shortDate(r.start, lang)} – ${shortDate(r.end, lang)}';
    final presets = [t('rival.cmp.p0'), t('rival.cmp.p1'), t('rival.cmp.p2'), t('rival.cmp.p3')];

    Widget periodChip(String label, DateTimeRange r, int days, bool isA) => Expanded(
          child: Pressable(
            onTap: () => _pick(isA),
            child: Container(
              padding: const EdgeInsets.all(Nz.s3),
              decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 18, height: 18, alignment: Alignment.center, decoration: BoxDecoration(color: isA ? c.pillDone : c.pillIdle, shape: BoxShape.circle), child: Text(label, style: NzText.tiny.copyWith(color: isA ? c.pillDoneText : c.text, fontSize: 10))),
                  const Spacer(),
                  Icon(Icons.date_range_rounded, size: 15, color: c.textFaint),
                ]),
                const SizedBox(height: 8),
                Text(range(r), style: NzText.bodyStrong.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(t('rival.cmp.days', {'n': days}), style: NzText.small.copyWith(color: c.textMuted)),
              ]),
            ),
          ),
        );

    final rows = [for (final k in compareKeys) _CmpRow(k, a.v[k], b.v[k], a.ideal[k])];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FadeIn(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SlidingTabs(tabs: presets, index: _preset, onChanged: (i) => setState(() => _preset = i)),
        ),
      ),
      const SizedBox(height: 12),
      FadeIn(index: 1, child: Row(children: [periodChip('A', ra, a.days, true), const SizedBox(width: 10), periodChip('B', rb, b.days, false)])),
      const SizedBox(height: 12),
      if (widget.wide)
        FadeIn(index: 2, child: _Table(rows: rows, cur: app.settings.currency))
      else
        for (var i = 0; i < rows.length; i++) FadeIn(index: i + 2, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _Card(row: rows[i], cur: app.settings.currency))),
    ]);
  }
}

class _CmpRow {
  final String key;
  final double? a, b, ideal;
  const _CmpRow(this.key, this.a, this.b, this.ideal);
  bool get lower => compareLowerBetter(key);
  double? get delta => a == null || b == null ? null : a! - b!;
  // true = better, false = worse, null = unchanged
  bool? get better {
    final d = delta;
    if (d == null || d.abs() < 1e-9) return null;
    return lower ? d < 0 : d > 0;
  }

  String fmt(double? v, String cur) {
    if (v == null) return '—';
    switch (key) {
      case 'prayers':
        return '${v.toStringAsFixed(1)}/5';
      case 'mosque':
      case 'habits':
      case 'match':
        return '${v.round()}%';
      case 'sleep':
      case 'social':
      case 'deep':
        return fmtMin(v);
      case 'spend':
      case 'spendDay':
        return money(v, currency: cur);
      case 'life':
        return '${v.round()}';
      default:
        return '${v.round()}';
    }
  }
}

class _Delta extends StatelessWidget {
  final _CmpRow row;
  final String cur;
  const _Delta({required this.row, required this.cur});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final d = row.delta;
    final better = row.better;
    if (d == null) return Text('—', style: NzText.smallStrong.copyWith(color: c.textFaint));
    final col = better == null ? c.textMuted : (better ? c.success : c.danger);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(better == null ? Icons.remove_rounded : (d > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded), size: 15, color: col),
      const SizedBox(width: 3),
      Flexible(child: Text(row.fmt(d.abs(), cur), style: NzText.smallStrong.copyWith(color: col), maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);
  }
}

class _Table extends StatelessWidget {
  final List<_CmpRow> rows;
  final String cur;
  const _Table({required this.rows, required this.cur});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget head(String s, {int flex = 2}) => Expanded(flex: flex, child: Overline(s));
    return Panel(
      child: Column(children: [
        Row(children: [head(t('rival.cmp.metric'), flex: 3), head('A'), head('B'), head('Δ'), head(t('rival.ideal'))]),
        Divider(height: 24, color: c.border),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 18, color: c.border.withValues(alpha: 0.6)),
          Row(children: [
            Expanded(flex: 3, child: Text(t('rival.cmp.${rows[i].key}'), style: NzText.bodyStrong.copyWith(color: c.text))),
            Expanded(flex: 2, child: Text(rows[i].fmt(rows[i].a, cur), style: NzText.number(18).copyWith(color: c.text))),
            Expanded(flex: 2, child: Text(rows[i].fmt(rows[i].b, cur), style: NzText.number(18).copyWith(color: c.textMuted))),
            Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _Delta(row: rows[i], cur: cur))),
            Expanded(flex: 2, child: Text(rows[i].fmt(rows[i].ideal, cur), style: NzText.small.copyWith(color: c.textFaint))),
          ]),
        ],
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final _CmpRow row;
  final String cur;
  const _Card({required this.row, required this.cur});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget col(String label, String value, Color color) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: NzText.tiny.copyWith(color: c.textFaint)),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: NzText.number(20).copyWith(color: color))),
          ]),
        );
    return Panel(
      padding: const EdgeInsets.all(Nz.s3 + 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(t('rival.cmp.${row.key}'), style: NzText.bodyStrong.copyWith(color: c.text))),
          _Delta(row: row, cur: cur),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          col('A', row.fmt(row.a, cur), c.text),
          col('B', row.fmt(row.b, cur), c.textMuted),
          col(t('rival.ideal'), row.fmt(row.ideal, cur), c.textFaint),
        ]),
      ]),
    );
  }
}
