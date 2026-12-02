import 'dart:math' as math;

import '../../core/platform/platform_services.dart';
import '../../ui/kit/kit.dart';
import 'planner.dart';
import 'project_detail.dart';

/// Dictate a project/tasks by voice → cleaned, structured plan → tasks.
Future<void> showVoiceCapture(BuildContext context, {String? projectId}) async {
  final id = await showNzSheet<String>(
    context,
    title: t('projects.voice.title'),
    maxWidth: 640,
    builder: (ctx) => _VoiceForm(projectId: projectId),
  );
  if (id == null || !context.mounted) return;
  toast(context, t('projects.voice.created'));
  if (projectId == null) {
    try {
      Nav.goTo(context, Section.projects);
      await WidgetsBinding.instance.endOfFrame;
      if (context.mounted) Nav.push(context, ProjectDetailPage(projectId: id));
    } catch (_) {}
  }
}

enum _Phase { capture, loading, preview }

class _VoiceForm extends StatefulWidget {
  final String? projectId;
  const _VoiceForm({this.projectId});
  @override
  State<_VoiceForm> createState() => _VoiceFormState();
}

class _VoiceFormState extends State<_VoiceForm> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  final _text = TextEditingController();
  late final PlatformServices _platform;
  bool _listening = false;
  bool? _speech; // null = checking
  String _prefix = '';
  String _lang = I18n.lang == 'fr' ? 'fr' : 'en';
  _Phase _phase = _Phase.capture;

  VoicePlan? _plan;
  final _name = TextEditingController();
  final _summary = TextEditingController();
  final List<TextEditingController> _titles = [];
  final List<TextEditingController> _msTitles = [];
  final List<bool> _include = [];
  bool _showClean = false;

  @override
  void initState() {
    super.initState();
    _platform = context.appRead.platform;
    _platform.speechAvailable().then((v) {
      if (mounted) setState(() => _speech = v);
    }).catchError((_) {
      if (mounted) setState(() => _speech = false);
    });
  }

  @override
  void dispose() {
    if (_listening) {
      _platform.stopListening();
    }
    _pulse.dispose();
    _text.dispose();
    _name.dispose();
    _summary.dispose();
    for (final c in [..._titles, ..._msTitles]) {
      c.dispose();
    }
    super.dispose();
  }

  // ───────────────── speech ─────────────────

  Future<void> _toggle() async {
    if (_listening) {
      await _stop();
    } else {
      await _start();
    }
  }

  Future<void> _start() async {
    if (_speech == false) {
      toast(context, t('projects.voice.unavailable'));
      return;
    }
    _prefix = _text.text.trim();
    try {
      setState(() => _listening = true);
      _pulse.repeat();
      await _platform.startListening(
        locale: _lang == 'fr' ? 'fr_FR' : 'en_US',
        onResult: (text, isFinal) {
          if (!mounted) return;
          // `text` is the full cumulative transcript of this listening session.
          final full = _prefix.isEmpty ? text : '$_prefix $text';
          setState(() {
            _text.value = TextEditingValue(text: full, selection: TextSelection.collapsed(offset: full.length));
            if (isFinal) {
              _listening = false;
              _pulse.stop();
            }
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      _pulse.stop();
      setState(() {
        _listening = false;
        _speech = false;
      });
      toast(context, t('projects.voice.unavailable'));
    }
  }

  Future<void> _stop() async {
    _pulse.stop();
    try {
      await _platform.stopListening();
    } catch (_) {}
    if (mounted) setState(() => _listening = false);
  }

  // ───────────────── organize ─────────────────

  Future<void> _organize() async {
    if (_listening) await _stop();
    final txt = _text.text.trim();
    if (txt.isEmpty || !mounted) return;
    setState(() => _phase = _Phase.loading);
    _pulse.repeat();
    final app = context.appRead;
    VoicePlan plan;
    try {
      plan = await organizeTranscript(app, txt, projectId: widget.projectId);
    } catch (_) {
      plan = localOrganize(txt);
    }
    if (!mounted) return;
    _pulse.stop();
    for (final c in [..._titles, ..._msTitles]) {
      c.dispose();
    }
    _titles
      ..clear()
      ..addAll(plan.tasks.map((e) => TextEditingController(text: e.title)));
    _msTitles
      ..clear()
      ..addAll(plan.milestones.map((e) => TextEditingController(text: e.title)));
    _include
      ..clear()
      ..addAll(plan.tasks.map((_) => true));
    _name.text = plan.projectName;
    _summary.text = plan.summary;
    setState(() {
      _plan = plan;
      _phase = _Phase.preview;
    });
  }

  // ───────────────── create ─────────────────

  void _create() {
    final plan = _plan!;
    final app = context.appRead;
    final base = today();
    final picked = <int>[for (var i = 0; i < plan.tasks.length; i++) if (_include[i] && _titles[i].text.trim().isNotEmpty) i];
    if (picked.isEmpty && plan.milestones.isEmpty) return;
    DateTime day(int off) => base.add(Duration(days: off.clamp(0, 3650)));

    String pid;
    Area area;
    if (widget.projectId != null) {
      pid = widget.projectId!;
      final p = app.projects.byId(pid);
      area = p?.area ?? Area.life;
      if (p != null && plan.milestones.isNotEmpty) {
        for (var i = 0; i < plan.milestones.length; i++) {
          final t = _msTitles[i].text.trim();
          if (t.isNotEmpty) p.milestones.add(Milestone(id: newId(), title: t, date: day(plan.milestones[i].dayOffset)));
        }
        app.projects.save(p);
      }
    } else {
      final kind = ProjectKind.values.firstWhere((k) => k.name == plan.kind, orElse: () => ProjectKind.personal);
      area = kind == ProjectKind.work ? Area.work : Area.life;
      final lastDay = picked.fold<int>(0, (m, i) => math.max(m, plan.tasks[i].dayOffset));
      final p = Project(
        id: newId(),
        name: _name.text.trim().isEmpty ? t('projects.voice.untitled') : _name.text.trim(),
        description: _summary.text.trim(),
        kind: kind,
        status: ProjectStatus.active,
        color: app.projects.length % Nz.palette.length,
        start: base,
        end: day(plan.endInDays ?? lastDay + 3),
        area: area,
        milestones: [
          for (var i = 0; i < plan.milestones.length; i++)
            if (_msTitles[i].text.trim().isNotEmpty) Milestone(id: newId(), title: _msTitles[i].text.trim(), date: day(plan.milestones[i].dayOffset)),
        ],
      );
      app.projects.save(p);
      pid = p.id;
    }
    String? prevId;
    for (final i in picked) {
      final pt = plan.tasks[i];
      final created = app.addTask(
        _titles[i].text.trim(),
        projectId: pid,
        due: day(pt.recurrence == 'none' ? pt.dayOffset : 0),
        priority: pt.priority,
        recurrence: Recurrence.values.firstWhere((r) => r.name == pt.recurrence, orElse: () => Recurrence.none),
        estimateMin: pt.estimateMin,
        notes: pt.notes,
        area: area,
      );
      if (pt.subtasks.isNotEmpty || (pt.afterPrevious && prevId != null)) {
        created.checklist = [for (final s in pt.subtasks) '0|$s'];
        if (pt.afterPrevious && prevId != null) created.dependsOn = [prevId];
        app.tasks.save(created);
      }
      prevId = created.id;
    }
    Navigator.of(context).pop(pid);
  }

  // ───────────────── UI ─────────────────

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: Nz.med,
      curve: Nz.ease,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: Nz.med,
        switchInCurve: Nz.ease,
        child: KeyedSubtree(
          key: ValueKey(_phase),
          child: switch (_phase) {
            _Phase.capture => _capture(context),
            _Phase.loading => _loading(context),
            _Phase.preview => _preview(context),
          },
        ),
      ),
    );
  }

  Widget _capture(BuildContext context) {
    final c = NzColors.of(context);
    final existing = context.app.projects.byId(widget.projectId)?.name;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (existing != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Center(child: StatusChip(label: t('projects.voice.addingTo', {'name': existing}), color: c.accent))),
      const SizedBox(height: 4),
      Center(child: _MicButton(listening: _listening, pulse: _pulse, onTap: _toggle)),
      const SizedBox(height: 14),
      Center(
        child: AnimatedSwitcher(
          duration: Nz.fast,
          child: Text(
            _speech == false ? t('projects.voice.unavailable') : (_listening ? t('projects.voice.listening') : t('projects.voice.tap')),
            key: ValueKey('$_listening$_speech'),
            textAlign: TextAlign.center,
            style: NzText.small.copyWith(color: _speech == false ? c.danger : c.textMuted),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Center(child: SlidingTabs(tabs: const ['EN', 'FR'], index: _lang == 'fr' ? 1 : 0, onChanged: (i) => setState(() => _lang = i == 1 ? 'fr' : 'en'))),
      const SizedBox(height: 14),
      NzField(controller: _text, hint: t('projects.voice.hint'), maxLines: 8, onChanged: (_) => setState(() {})),
      const SizedBox(height: 14),
      NzButton(label: t('projects.voice.organize'), icon: Icons.auto_awesome_rounded, expand: true, onTap: _text.text.trim().isEmpty ? null : _organize),
    ]);
  }

  Widget _loading(BuildContext context) {
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      Center(child: Text(t('projects.voice.organizing'), style: NzText.small.copyWith(color: c.textMuted))),
      const SizedBox(height: 18),
      for (var i = 0; i < 5; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Shimmer(anim: _pulse, height: i == 0 ? 46 : 54, delay: i * 0.12),
        ),
    ]);
  }

  Widget _preview(BuildContext context) {
    final c = NzColors.of(context);
    final plan = _plan!;
    final adding = widget.projectId != null;
    final count = [for (var i = 0; i < _include.length; i++) if (_include[i]) i].length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        StatusChip(label: plan.source == 'ai' ? t('projects.voice.sourceAi') : t('projects.voice.sourceLocal'), color: plan.source == 'ai' ? c.accent : c.textMuted, icon: plan.source == 'ai' ? Icons.auto_awesome_rounded : Icons.offline_bolt_outlined),
        const Spacer(),
        if (plan.endInDays != null) MetaItem(icon: Icons.flag_outlined, text: t('projects.voice.endsIn', {'n': plan.endInDays})),
      ]),
      const SizedBox(height: 12),
      if (!adding) ...[
        NzField(controller: _name, hint: t('projects.nameHint')),
        const SizedBox(height: 8),
        ChoiceRow<String>(
          values: ProjectKind.values.map((k) => k.name).toList(),
          selected: plan.kind,
          wrap: false,
          label: (k) => t('projects.kind.$k'),
          onSelect: (k) => setState(() => plan.kind = k),
        ),
        const SizedBox(height: 8),
      ],
      NzField(controller: _summary, hint: t('projects.description'), maxLines: 3),
      SectionLabelV(t('projects.voice.tasks'), count: plan.tasks.length),
      if (plan.tasks.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(t('projects.voice.noTasks'), style: NzText.small.copyWith(color: c.textMuted))),
      for (var i = 0; i < plan.tasks.length; i++) _taskRow(c, plan, i),
      if (plan.milestones.isNotEmpty) ...[
        SectionLabelV(t('projects.milestones'), count: plan.milestones.length),
        for (var i = 0; i < plan.milestones.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.flag_outlined, size: 16, color: c.textMuted),
              const SizedBox(width: 8),
              Expanded(child: NzField(controller: _msTitles[i])),
              const SizedBox(width: 8),
              _MiniMenu<int>(
                label: t('projects.voice.day', {'n': plan.milestones[i].dayOffset}),
                options: [for (final d in _dayOptions) (d, t('projects.voice.day', {'n': d}))],
                onSelected: (d) => setState(() => plan.milestones[i].dayOffset = d),
              ),
            ]),
          ),
      ],
      if (plan.cleanTranscript.isNotEmpty) ...[
        const SizedBox(height: 8),
        Pressable(
          onTap: () => setState(() => _showClean = !_showClean),
          child: Row(children: [
            Icon(_showClean ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18, color: c.textMuted),
            const SizedBox(width: 4),
            Text(t('projects.voice.cleanTranscript'), style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        ),
        AnimatedSize(
          duration: Nz.med,
          curve: Nz.ease,
          alignment: Alignment.topCenter,
          child: _showClean
              ? Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
                  child: Text(plan.cleanTranscript, style: NzText.small.copyWith(color: c.textMuted)),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
      const SizedBox(height: 16),
      Row(children: [
        NzButton(label: t('projects.voice.back'), kind: BtnKind.ghost, icon: Icons.arrow_back_rounded, onTap: () => setState(() => _phase = _Phase.capture)),
        const SizedBox(width: 8),
        Expanded(child: NzButton(label: t('projects.voice.create', {'n': count}), icon: Icons.check_rounded, expand: true, onTap: (count == 0 && plan.milestones.isEmpty) ? null : _create)),
      ]),
    ]);
  }

  static const _dayOptions = [0, 1, 2, 3, 4, 5, 6, 7, 10, 14, 21, 30, 45, 60, 90];
  static const _estOptions = [5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240];

  Widget _taskRow(NzColors c, VoicePlan plan, int i) {
    final tk = plan.tasks[i];
    final on = _include[i];
    return AnimatedOpacity(
      duration: Nz.fast,
      opacity: on ? 1 : 0.45,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: _Tick(on: on, onTap: () => setState(() => _include[i] = !on))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: _titles[i],
                style: NzText.bodyStrong.copyWith(color: c.text),
                cursorColor: c.accent,
                maxLines: 2,
                minLines: 1,
                decoration: const InputDecoration(isDense: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.symmetric(vertical: 2)),
              ),
              if (tk.afterPrevious) Text(t('projects.voice.afterPrev'), style: NzText.tiny.copyWith(color: c.accent)),
              for (final s in tk.subtasks)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(children: [
                    Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: c.textFaint),
                    const SizedBox(width: 4),
                    Expanded(child: Text(s, style: NzText.small.copyWith(color: c.textMuted))),
                  ]),
                ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                _MiniMenu<int>(
                  icon: Icons.hourglass_empty_rounded,
                  label: _est(tk.estimateMin),
                  options: [for (final e in _estOptions) (e, _est(e))],
                  onSelected: (e) => setState(() => tk.estimateMin = e),
                ),
                _MiniMenu<int>(
                  icon: Icons.event_rounded,
                  label: tk.recurrence != 'none' ? t('projects.voice.dayZero') : t('projects.voice.day', {'n': tk.dayOffset}),
                  options: [for (final d in _dayOptions) (d, t('projects.voice.day', {'n': d}))],
                  onSelected: (d) => setState(() => tk.dayOffset = d),
                ),
                _MiniMenu<String>(
                  icon: Icons.repeat_rounded,
                  label: t('tasks.rec.${tk.recurrence}'),
                  active: tk.recurrence != 'none',
                  options: [for (final r in const ['none', 'daily', 'weekdays', 'weekly']) (r, t('tasks.rec.$r'))],
                  onSelected: (r) => setState(() => tk.recurrence = r),
                ),
                _MiniMenu<int>(
                  icon: Icons.flag_rounded,
                  label: t('tasks.prio.${tk.priority.clamp(0, 2)}'),
                  active: tk.priority >= 2,
                  options: [for (final p in const [0, 1, 2]) (p, t('tasks.prio.$p'))],
                  onSelected: (p) => setState(() => tk.priority = p),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  String _est(int m) => m < 60 ? '$m${t('common.min')}' : (m % 60 == 0 ? '${m ~/ 60}${t('common.h')}' : '${m ~/ 60}${t('common.h')}${two(m % 60)}');
}

class SectionLabelV extends StatelessWidget {
  final String text;
  final int count;
  const SectionLabelV(this.text, {super.key, required this.count});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(children: [Text(text.toUpperCase(), style: NzText.overline.copyWith(color: c.textFaint)), const SizedBox(width: 8), Text('$count', style: NzText.tiny.copyWith(color: c.textFaint))]),
    );
  }
}

class _Tick extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const _Tick({required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.85,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.fast,
        width: 22,
        height: 22,
        decoration: BoxDecoration(color: on ? c.pillDone : Colors.transparent, borderRadius: BorderRadius.circular(7), border: Border.all(color: on ? c.pillDone : c.textFaint, width: 1.6)),
        child: on ? Icon(Icons.check_rounded, size: 15, color: c.pillDoneText) : null,
      ),
    );
  }
}

class _MiniMenu<T> extends StatelessWidget {
  final String label;
  final IconData? icon;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final bool active;
  const _MiniMenu({required this.label, this.icon, required this.options, required this.onSelected, this.active = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return PopupMenuButton<T>(
      tooltip: '',
      onSelected: onSelected,
      color: c.panelAlt,
      constraints: const BoxConstraints(maxHeight: 320),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Nz.r2), side: BorderSide(color: c.border)),
      itemBuilder: (_) => [for (final o in options) PopupMenuItem<T>(value: o.$1, height: 36, child: Text(o.$2, style: NzText.small.copyWith(color: c.text)))],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: active ? c.accent.withValues(alpha: 0.14) : c.panel, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: active ? c.accent.withValues(alpha: 0.5) : c.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: active ? c.accent : c.textMuted), const SizedBox(width: 4)],
          Text(label, style: NzText.tiny.copyWith(color: active ? c.accent : c.textMuted)),
        ]),
      ),
    );
  }
}

/// Big round mic button with pulsing rings while listening.
class _MicButton extends StatelessWidget {
  final bool listening;
  final Animation<double> pulse;
  final VoidCallback onTap;
  const _MicButton({required this.listening, required this.pulse, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(alignment: Alignment.center, children: [
        if (listening)
          AnimatedBuilder(
            animation: pulse,
            builder: (_, __) => Stack(alignment: Alignment.center, children: [
              for (var i = 0; i < 3; i++)
                () {
                  final v = (pulse.value + i / 3) % 1.0;
                  return Opacity(
                    opacity: (1 - v) * 0.5,
                    child: Container(width: 92 + v * 58, height: 92 + v * 58, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.accent, width: 2))),
                  );
                }(),
            ]),
          ),
        Pressable(
          scale: 0.92,
          onTap: onTap,
          child: AnimatedContainer(
            duration: Nz.med,
            curve: Nz.ease,
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: listening ? c.accentGradient : null,
              color: listening ? null : c.panelAlt,
              border: Border.all(color: listening ? Colors.transparent : c.border),
              boxShadow: listening ? [BoxShadow(color: c.accent.withValues(alpha: 0.35), blurRadius: 28)] : null,
            ),
            child: AnimatedSwitcher(
              duration: Nz.fast,
              child: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded, key: ValueKey(listening), size: 38, color: listening ? const Color(0xFF1A1206) : c.text),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Loading skeleton with a moving highlight.
class _Shimmer extends StatelessWidget {
  final Animation<double> anim;
  final double height;
  final double delay;
  const _Shimmer({required this.anim, required this.height, this.delay = 0});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return AnimatedBuilder(
      animation: anim,
      builder: (_, __) {
        final v = (anim.value + delay) % 1.0;
        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Nz.r3),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + v * 3, 0),
              end: Alignment(-0.5 + v * 3, 0),
              colors: [c.panelAlt, c.pillIdle, c.panelAlt],
            ),
          ),
        );
      },
    );
  }
}
