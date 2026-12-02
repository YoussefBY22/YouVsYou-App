import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import 'project_editor.dart';
import 'project_widgets.dart';
import 'voice_capture.dart';

class ProjectsDesktopView extends StatefulWidget {
  const ProjectsDesktopView({super.key});
  @override
  State<ProjectsDesktopView> createState() => _ProjectsDesktopViewState();
}

class _ProjectsDesktopViewState extends State<ProjectsDesktopView> {
  int _tab = 0;
  SlateFilter _filter = SlateFilter.all;
  bool _archived = false;

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final live = app.projects.all.where((p) => !p.archived).toList();
    final inProgress = live.where((p) => p.status == ProjectStatus.active || p.status == ProjectStatus.review).length;
    final dueWeek = live.where((p) {
      if (p.end == null || p.status == ProjectStatus.done) return false;
      final d = dateOnly(p.end!).difference(today()).inDays;
      return d >= 0 && d <= 7;
    }).length;
    final archivedCount = app.projects.all.where((p) => p.archived).length;
    final pool = app.projects.all.where((p) => p.archived == _archived).toList();
    final shown = sortedProjects(pool.where((p) => matchesFilter(p, _filter)));

    return DesktopScroll(children: [
      PageTitle(
        title: t('nav.projects'),
        subtitle: t('projects.subtitle', {'n': inProgress, 'm': dueWeek}),
        actions: [
          TutorialTarget(id: 'projects.voice', child: NzButton(label: t('projects.voice.title'), icon: Icons.mic_none_rounded, kind: BtnKind.ghost, onTap: () => showVoiceCapture(context))),
          const SizedBox(width: 8),
          TutorialTarget(id: 'projects.new', child: NzButton(label: t('projects.new'), icon: Icons.add_rounded, onTap: () => showProjectEditor(context))),
        ],
      ),
      const SizedBox(height: Nz.s4),
      SlidingTabs(tabs: [t('projects.tab.slate'), t('projects.tab.timeline')], index: _tab, underline: true, onChanged: (i) => setState(() => _tab = i)),
      const SizedBox(height: Nz.s4),
      if (_tab == 0) ...[
        Row(children: [
          SlidingTabs(
            tabs: [for (final f in SlateFilter.values) t('projects.filter.${f.name}')],
            index: _filter.index,
            onChanged: (i) => setState(() => _filter = SlateFilter.values[i]),
          ),
          const Spacer(),
          if (archivedCount > 0 || _archived)
            Pressable(
              onTap: () => setState(() => _archived = !_archived),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_archived ? Icons.folder_open_rounded : Icons.archive_outlined, size: 15, color: c.textMuted),
                  const SizedBox(width: 6),
                  Text(_archived ? t('projects.backToActive') : t('projects.archivedN', {'n': archivedCount}), style: NzText.small.copyWith(color: c.textMuted)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: Nz.s4),
        if (shown.isEmpty)
          Panel(child: EmptyState(icon: Icons.folder_open_rounded, title: t('projects.empty'), action: NzButton(label: t('projects.new'), icon: Icons.add_rounded, onTap: () => showProjectEditor(context))))
        else
          LayoutBuilder(builder: (context, box) {
            final cols = box.maxWidth >= 1100 ? 3 : (box.maxWidth >= 680 ? 2 : 1);
            const gap = 14.0;
            final w = (box.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (var i = 0; i < shown.length; i++) SizedBox(width: w, child: ProjectCard(key: ValueKey(shown[i].id), project: shown[i], index: i)),
            ]);
          }),
      ] else
        Panel(
          title: t('projects.timeline.title'),
          subtitle: t('projects.timeline.sub'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [LegendDot(t('projects.legendDone'), c.accent), const SizedBox(width: 12), LegendDot(t('projects.legendToGo'), c.pillIdle)]),
          child: Builder(builder: (context) {
            final list = sortedProjects(app.projects.all.where((p) => !p.archived));
            if (list.isEmpty) return EmptyState(icon: Icons.timeline_rounded, title: t('projects.empty'));
            return GanttTimeline(rows: projectGanttRows(context, app, list), labelWidth: 200, rowHeight: 46);
          }),
        ),
    ]);
  }
}
