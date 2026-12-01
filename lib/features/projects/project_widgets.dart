import '../../ui/kit/kit.dart';
import 'project_detail.dart';

String kindLabel(ProjectKind k) => t('projects.kind.${k.name}');
String pStatusLabel(ProjectStatus s) => t('projects.status.${s.name}');

Color pStatusColor(NzColors c, ProjectStatus s) => switch (s) {
      ProjectStatus.planning => c.textMuted,
      ProjectStatus.active => c.accent,
      ProjectStatus.review => c.info,
      ProjectStatus.paused => c.textFaint,
      ProjectStatus.done => c.success,
    };

/// Slate filter: all / planning / active (+paused) / review / done.
enum SlateFilter { all, planning, active, review, done }

bool matchesFilter(Project p, SlateFilter f) => switch (f) {
      SlateFilter.all => true,
      SlateFilter.planning => p.status == ProjectStatus.planning,
      SlateFilter.active => p.status == ProjectStatus.active || p.status == ProjectStatus.paused,
      SlateFilter.review => p.status == ProjectStatus.review,
      SlateFilter.done => p.status == ProjectStatus.done,
    };

List<Task> projectTasks(AppState app, Project p, {bool recurring = true}) =>
    app.tasks.all.where((x) => x.projectId == p.id && (recurring || !x.isRecurring)).toList();

(int, int) taskCounts(AppState app, Project p) {
  final l = projectTasks(app, p, recurring: false);
  return (l.where((x) => x.isDone).length, l.length);
}

/// Sort: pinned first, then active before planning/review/paused/done, then nearest end.
List<Project> sortedProjects(Iterable<Project> src) {
  int rank(Project p) => switch (p.status) {
        ProjectStatus.active => 0,
        ProjectStatus.review => 1,
        ProjectStatus.planning => 2,
        ProjectStatus.paused => 3,
        ProjectStatus.done => 4,
      };
  final l = src.toList();
  l.sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    if (rank(a) != rank(b)) return rank(a) - rank(b);
    final ae = a.end?.millisecondsSinceEpoch ?? 1 << 50, be = b.end?.millisecondsSinceEpoch ?? 1 << 50;
    return ae.compareTo(be);
  });
  return l;
}

/// "in 9 days" / "Done" / "3 days late".
String daysLeftText(Project p, double progress) {
  if (p.status == ProjectStatus.done || progress >= 1) return t('projects.deliveredMeta');
  if (p.end == null) return '—';
  return relativeDay(p.end!, I18n.lang);
}

bool isLate(Project p, double progress) => p.status != ProjectStatus.done && progress < 1 && p.end != null && dateOnly(p.end!).isBefore(today());

List<String> avatarLabels(AppState app, Project p) {
  final src = p.milestones.isNotEmpty ? p.milestones.map((m) => m.title).toList() : projectTasks(app, p).map((x) => x.title).toList();
  final out = [for (final s in src) if (s.trim().isNotEmpty) s.trim().characters.first.toUpperCase()];
  if (out.isEmpty) return [kindLabel(p.kind).characters.first.toUpperCase()];
  return out;
}

void openProject(BuildContext context, Project p) => Nav.push(context, ProjectDetailPage(projectId: p.id));

/// The "slate" card (reference): kind overline, ring, status chip, meta, progress line, avatars and money / milestones.
class ProjectCard extends StatelessWidget {
  final Project project;
  final int index;
  const ProjectCard({super.key, required this.project, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final p = project;
    final prog = projectProgress(p, app.tasks.all);
    final (done, total) = taskCounts(app, p);
    final col = paletteColor(p.color);
    final late = isLate(p, prog);
    final ms = p.milestones;
    return FadeIn(
      index: index,
      child: Panel(
        onTap: () => openProject(context, p),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Expanded(child: Overline(kindLabel(p.kind))),
            Pressable(
              scale: 0.8,
              onTap: () {
                p.pinned = !p.pinned;
                app.projects.save(p);
              },
              child: AnimatedContainer(
                duration: Nz.fast,
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: p.pinned ? c.pillDone : c.panelAlt, shape: BoxShape.circle),
                child: Icon(p.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, size: 14, color: p.pinned ? c.pillDoneText : c.textMuted),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            ProgressRing(value: prog, size: 50, stroke: 4, color: prog >= 1 ? null : col),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.h3.copyWith(color: c.text)),
                if (p.subtitle.isNotEmpty) Text(p.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.textMuted)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            StatusChip(label: pStatusLabel(p.status), color: pStatusColor(c, p.status)),
            if (total > 0) MetaItem(icon: Icons.check_circle_outline_rounded, text: '$done/$total'),
            MetaItem(icon: Icons.schedule_rounded, text: daysLeftText(p, prog), color: late ? c.danger : null),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Text(t('projects.progress'), style: NzText.tiny.copyWith(color: c.textFaint)),
            const Spacer(),
            Text(pct(prog), style: NzText.tiny.copyWith(color: c.textMuted)),
          ]),
          const SizedBox(height: 6),
          ProgressLine(value: prog, color: prog >= 1 ? c.pillDone : null),
          const SizedBox(height: 14),
          Row(children: [
            AvatarStack(labels: avatarLabels(app, p), max: 4),
            const Spacer(),
            if (p.budget > 0)
              Text(money(p.budget, currency: app.settings.currency, compact: true), style: NzText.number(14, w: FontWeight.w500).copyWith(color: c.text))
            else if (ms.isNotEmpty)
              MetaItem(icon: Icons.flag_outlined, text: '${ms.where((m) => m.done).length}/${ms.length}'),
          ]),
        ]),
      ),
    );
  }
}

/// Gantt rows for a list of projects.
List<GanttRow> projectGanttRows(BuildContext context, AppState app, List<Project> list) {
  return [
    for (final p in list)
      () {
        final s = dateOnly(p.start ?? p.createdAt);
        var e = p.end == null ? s.add(const Duration(days: 30)) : dateOnly(p.end!);
        if (e.isBefore(s)) e = s;
        return GanttRow(
          title: p.name,
          subtitle: '${kindLabel(p.kind)} · ${pStatusLabel(p.status)}',
          start: s,
          end: e,
          progress: projectProgress(p, app.tasks.all),
          color: paletteColor(p.color),
          onTap: () => openProject(context, p),
        );
      }(),
  ];
}

class LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  const LegendDot(this.label, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: NzText.tiny.copyWith(color: NzColors.of(context).textMuted)),
      ]);
}
