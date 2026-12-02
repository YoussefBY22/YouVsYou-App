import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'project_editor.dart';
import 'project_widgets.dart';
import 'voice_capture.dart';

class ProjectsMobileView extends StatefulWidget {
  const ProjectsMobileView({super.key});
  @override
  State<ProjectsMobileView> createState() => _ProjectsMobileViewState();
}

class _ProjectsMobileViewState extends State<ProjectsMobileView> {
  int _tab = 0;
  SlateFilter _filter = SlateFilter.all;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final live = app.projects.all.where((p) => !p.archived).toList();
    final inProgress = live.where((p) => p.status == ProjectStatus.active || p.status == ProjectStatus.review).length;
    final shown = sortedProjects(live.where((p) => matchesFilter(p, _filter)));
    return MobileScroll(children: [
      MobileHeader(
        title: t('nav.projects'),
        subtitle: t('projects.subtitleMobile', {'n': inProgress}),
        actions: [
          TutorialTarget(id: 'projects.voice', circle: true, child: NzIconButton(icon: Icons.mic_none_rounded, onTap: () => showVoiceCapture(context))),
          TutorialTarget(id: 'projects.new', circle: true, child: NzIconButton(icon: Icons.add_rounded, color: const Color(0xFF1A1206), background: c.accent, onTap: () => showProjectEditor(context))),
        ],
      ),
      SlidingTabs(tabs: [t('projects.tab.slate'), t('projects.tab.timeline')], index: _tab, expand: true, onChanged: (i) => setState(() => _tab = i)),
      const SizedBox(height: Nz.s3),
      ChoiceRow<SlateFilter>(
        values: SlateFilter.values,
        selected: _filter,
        wrap: false,
        label: (f) => t('projects.filter.${f.name}'),
        onSelect: (f) => setState(() => _filter = f),
      ),
      const SizedBox(height: Nz.s3),
      if (shown.isEmpty)
        EmptyState(icon: Icons.folder_open_rounded, title: t('projects.empty'), action: NzButton(label: t('projects.new'), icon: Icons.add_rounded, onTap: () => showProjectEditor(context)))
      else if (_tab == 0)
        for (var i = 0; i < shown.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: ProjectCard(key: ValueKey(shown[i].id), project: shown[i], index: i))
      else ...[
        Row(children: [LegendDot(t('projects.legendDone'), c.accent), const SizedBox(width: 12), LegendDot(t('projects.legendToGo'), c.pillIdle)]),
        const SizedBox(height: Nz.s3),
        _MobileTimeline(projects: shown),
      ],
    ]);
  }
}

/// Compact vertical list of bars positioned on a shared time axis.
class _MobileTimeline extends StatelessWidget {
  final List<Project> projects;
  const _MobileTimeline({required this.projects});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final rows = projectGanttRows(context, app, projects);
    var from = rows.map((r) => r.start).reduce((a, b) => a.isBefore(b) ? a : b);
    var to = rows.map((r) => r.end).reduce((a, b) => a.isAfter(b) ? a : b);
    if (from.isAfter(today())) from = today();
    if (to.isBefore(today())) to = today();
    final total = (to.difference(from).inDays + 1).clamp(7, 3650);
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: LayoutBuilder(builder: (context, box) {
        double x(DateTime d) => d.difference(from).inDays / total * box.maxWidth;
        final todayX = x(today());
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < rows.length; i++)
            Pressable(
              onTap: rows[i].onTap,
              scale: 0.98,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(rows[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: c.text))),
                    Text(pct(rows[i].progress), style: NzText.tiny.copyWith(color: c.textMuted)),
                  ]),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 14,
                    child: Stack(children: [
                      Positioned.fill(child: Container(decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(7)))),
                      Positioned(
                        left: x(rows[i].start),
                        width: (x(rows[i].end.add(const Duration(days: 1))) - x(rows[i].start)).clamp(14.0, box.maxWidth),
                        top: 0,
                        bottom: 0,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 450 + i * 60),
                          curve: Nz.ease,
                          builder: (_, v, __) => Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: v,
                              child: Container(
                                decoration: BoxDecoration(color: c.pillIdle, borderRadius: BorderRadius.circular(7)),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: rows[i].progress.clamp(0.0, 1.0),
                                  child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [rows[i].color ?? c.bronze, c.accent]), borderRadius: BorderRadius.circular(7))),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(left: todayX, top: 0, bottom: 0, child: Container(width: 1.5, color: c.accent.withValues(alpha: 0.8))),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  Text('${shortDate(rows[i].start, I18n.lang)} → ${shortDate(rows[i].end, I18n.lang)}', style: NzText.tiny.copyWith(color: c.textFaint, fontSize: 10)),
                ]),
              ),
            ),
        ]);
      }),
    );
  }
}
