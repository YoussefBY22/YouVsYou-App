import '../kit/kit.dart';

class _Hit {
  final IconData icon;
  final String title;
  final String subtitle;
  final Section section;
  const _Hit(this.icon, this.title, this.subtitle, this.section);
}

/// Ctrl+K style search across tasks, projects, habits, goals, events, transactions.
Future<void> showGlobalSearch(BuildContext context) async {
  final picked = await showNzSheet<Section>(context, maxWidth: 620, builder: (ctx) => const _SearchBody());
  if (picked != null && context.mounted) Nav.goTo(context, picked);
}

class _SearchBody extends StatefulWidget {
  const _SearchBody();
  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  String q = '';

  List<_Hit> _search(AppState app) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return [];
    bool m(String x) => x.toLowerCase().contains(s);
    final out = <_Hit>[
      for (final p in app.projects.all.where((p) => m(p.name) || m(p.subtitle))) _Hit(Icons.folder_open_rounded, p.name, p.subtitle, Section.projects),
      for (final x in app.tasks.all.where((x) => m(x.title) || m(x.notes))) _Hit(Icons.check_box_outlined, x.title, app.projects.byId(x.projectId)?.name ?? t('nav.tasks'), Section.tasks),
      for (final h in app.habits.all.where((h) => m(h.name))) _Hit(Icons.local_fire_department_rounded, h.name, t('nav.habits'), Section.habits),
      for (final g in app.goals.all.where((g) => m(g.title))) _Hit(Icons.flag_outlined, g.title, t('nav.goals'), Section.goals),
      for (final e in app.events.all.where((e) => m(e.title))) _Hit(Icons.event_outlined, e.title, shortDate(e.start, I18n.lang), Section.calendar),
      for (final x in app.txns.all.where((x) => m(x.note)).take(20))
        _Hit(Icons.receipt_long_outlined, x.note, '${money(x.amount, currency: app.settings.currency)} · ${shortDate(x.date, I18n.lang)}', Section.budget),
    ];
    return out.take(40).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final hits = _search(context.app);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NzField(autofocus: true, hint: t('common.search'), icon: Icons.search_rounded, onChanged: (v) => setState(() => q = v)),
      const SizedBox(height: 10),
      if (q.isNotEmpty && hits.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(t('common.noResults'), textAlign: TextAlign.center, style: NzText.body.copyWith(color: c.textMuted))),
      for (final h in hits)
        Pressable(
          scale: 0.99,
          onTap: () => Navigator.pop(context, h.section),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Icon(h.icon, size: 18, color: c.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.bodyStrong.copyWith(color: c.text)),
                  if (h.subtitle.isNotEmpty) Text(h.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textFaint)),
                ]),
              ),
              Text(t(h.section.labelKey), style: NzText.tiny.copyWith(color: c.textFaint)),
            ]),
          ),
        ),
    ]);
  }
}
