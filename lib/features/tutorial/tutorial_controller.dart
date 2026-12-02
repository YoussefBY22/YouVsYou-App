import 'package:flutter/widgets.dart';

import '../../state/app_state.dart';
import '../../ui/shell/nav.dart';
import 'tutorial_steps.dart';

/// Runs the tutorial: which steps, where we are, XP given at the end.
class TutorialController extends ChangeNotifier {
  TutorialController._();
  static final TutorialController instance = TutorialController._();

  AppState? _app;
  List<TStep> _steps = const [];
  int _index = 0;
  int? _baseline; // counter value when an 'act' step started

  /// Set by the shell so steps can open the section they talk about.
  void Function(Section)? go;

  bool get active => _steps.isNotEmpty;
  TStep? get step => active ? _steps[_index] : null;
  int get index => _index;
  int get length => _steps.length;

  /// Position inside the current module (1-based) and its size.
  (int, int) get moduleProgress {
    final s = step;
    if (s == null) return (0, 0);
    final inModule = _steps.where((x) => x.module == s.module).toList();
    return (inModule.indexOf(s) + 1, inModule.length);
  }

  /// Shown after the last step: XP earned by this run (null = nothing to show).
  int? finishedXp;

  /// True when this run skipped a module whose XP was not earned yet (end text says so).
  bool skippedUnearned = false;

  void start(AppState app, Iterable<String> modules, {required bool desktop}) {
    _app = app;
    _steps = stepsFor(modules, desktop: desktop);
    _index = 0;
    finishedXp = null;
    skippedUnearned = false;
    app.removeListener(_onApp);
    app.addListener(_onApp);
    _enter();
  }

  void _enter() {
    final s = step;
    if (s == null) return;
    if (s.section != null) go?.call(s.section!);
    _baseline = s.kind == TKind.act && _app != null ? s.counter?.call(_app!) : null;
    notifyListeners();
  }

  void _onApp() {
    final s = step;
    if (s == null || s.kind != TKind.act || _app == null || _baseline == null) return;
    if (s.counter!(_app!) != _baseline) {
      _baseline = null;
      Future.delayed(const Duration(milliseconds: 500), () {
        if (step == s) next();
      });
    }
  }

  void next() {
    final s = step;
    if (s == null) return;
    final lastOfModule = _index == _steps.length - 1 || _steps[_index + 1].module != s.module;
    var gained = 0;
    if (lastOfModule) gained += _completeModule(s.module);
    if (_index == _steps.length - 1) {
      gained += _completeTour();
      _finish(gained);
      return;
    }
    _pending += gained;
    _index++;
    _enter();
  }

  int _pending = 0; // XP of modules finished during this run

  void back() {
    if (_index == 0) return;
    _index--;
    _enter();
  }

  void skipModule() {
    final s = step;
    if (s == null) return;
    if (!(_app?.settings.tutorialDone.contains(s.module) ?? true)) skippedUnearned = true;
    var i = _index;
    while (i < _steps.length && _steps[i].module == s.module) {
      i++;
    }
    if (i >= _steps.length) {
      _finish(_completeTour());
      return;
    }
    _index = i;
    _enter();
  }

  void quit() {
    _app?.removeListener(_onApp);
    _steps = const [];
    _pending = 0;
    finishedXp = null;
    notifyListeners();
  }

  void closeSummary() {
    finishedXp = null;
    notifyListeners();
  }

  void _finish(int gained) {
    _app?.removeListener(_onApp);
    finishedXp = _pending + gained;
    _pending = 0;
    _steps = const [];
    go?.call(Section.overview);
    notifyListeners();
  }

  int _completeModule(String module) {
    final app = _app;
    if (app == null || app.settings.tutorialDone.contains(module)) return 0;
    app.updateSettings((x) {
      x.tutorialDone = [...x.tutorialDone, module];
      x.bonusXp += xpPerModule;
    });
    return xpPerModule;
  }

  int _completeTour() {
    final app = _app;
    if (app == null || app.settings.tutorialDone.contains('all')) return 0;
    if (!tutorialModules.every(app.settings.tutorialDone.contains)) return 0;
    app.updateSettings((x) {
      x.tutorialDone = [...x.tutorialDone, 'all'];
      x.bonusXp += xpWholeTour;
    });
    return xpWholeTour;
  }
}
