import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Marks a piece of interface the tutorial can point at, by a stable id
/// ('nav.add', 'budget.range'…). Steps refer to ids, never to widgets, so moving
/// a widget only means moving its TutorialTarget.
class TutorialTarget extends StatefulWidget {
  final String id;
  final bool circle;
  final Widget child;
  const TutorialTarget({super.key, required this.id, required this.child, this.circle = false});

  @override
  State<TutorialTarget> createState() => _TutorialTargetState();
}

class _TutorialTargetState extends State<TutorialTarget> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    TutorialTargets._add(widget.id, _key, widget.circle);
  }

  @override
  void didUpdateWidget(TutorialTarget old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      TutorialTargets._remove(old.id, _key);
      TutorialTargets._add(widget.id, _key, widget.circle);
    }
  }

  @override
  void dispose() {
    TutorialTargets._remove(widget.id, _key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: _key, child: widget.child);
}

/// Where a target is on screen right now.
class TargetHit {
  final Rect rect;
  final bool circle;
  final BuildContext context;
  const TargetHit(this.rect, this.circle, this.context);
}

class TutorialTargets {
  static final Map<String, List<(GlobalKey, bool)>> _all = {};

  static void _add(String id, GlobalKey k, bool circle) => (_all[id] ??= []).add((k, circle));
  static void _remove(String id, GlobalKey k) => _all[id]?.removeWhere((e) => e.$1 == k);

  /// Ids that are on screen right now (used by the guard test and the debug listing).
  static Iterable<String> get visibleIds => _all.keys.where((id) => find(id) != null);

  /// First visible instance of [id] (sections that are not shown stay mounted
  /// but offstage, so offstage copies are skipped).
  static TargetHit? find(String id) {
    for (final (k, circle) in _all[id] ?? const <(GlobalKey, bool)>[]) {
      final ro = k.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.attached || !ro.hasSize) continue;
      if (_hidden(ro)) continue;
      final rect = ro.localToGlobal(Offset.zero) & ro.size;
      if (rect.isEmpty || rect.width < 1) continue;
      return TargetHit(rect, circle, k.currentContext!);
    }
    return null;
  }

  static bool _hidden(RenderObject ro) {
    RenderObject? p = ro;
    while (p != null) {
      if (p is RenderOffstage && p.offstage) return true;
      if (p is RenderOpacity && p.opacity == 0) return true;
      p = p.parent;
    }
    return false;
  }
}
