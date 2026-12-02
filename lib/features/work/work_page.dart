import '../../features/tutorial/tutorial_target.dart';
import '../../ui/kit/kit.dart';
import '../settings/settings_widgets.dart' show TimeChip, SettingRow;
import 'work_logic.dart';

/// Work section: what the user's work situation is, fixed hours (only if they have some)
/// and the recurring commitments of the week. Nothing assumes a 9-to-5.
class WorkPage extends StatelessWidget {
  const WorkPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => MobileScroll(children: [
          MobileHeader(title: t('nav.work'), subtitle: _subtitle(context.app)),
          ..._body(context),
        ]),
        desktop: (_) => DesktopScroll(maxWidth: 820, children: [
          PageTitle(title: t('nav.work'), subtitle: _subtitle(context.app)),
          const SizedBox(height: Nz.s4),
          ..._body(context),
        ]),
      );
}

String _subtitle(AppState app) {
  final s = app.settings;
  if (s.workStatus.isEmpty) return t('work.subtitleUnset');
  final n = commitmentsOf(s).length;
  final hours = s.workEnabled ? ' · ${s.workStart}–${s.workEnd}' : '';
  return '${t('work.status.${s.workStatus}')}$hours · ${t('work.commitmentsCount', {'n': n})}';
}

List<Widget> _body(BuildContext context) {
  final s = context.app.settings;
  return [
    const FadeIn(child: TutorialTarget(id: 'work.status', child: _StatusPanel())),
    if (s.workStatus.isNotEmpty) ...[
      const SizedBox(height: Nz.s4),
      const FadeIn(index: 1, child: _HoursPanel()),
    ],
    // commitments exist whatever the situation (job search, classes, volunteering…)
    const SizedBox(height: Nz.s4),
    const FadeIn(index: 2, child: TutorialTarget(id: 'work.commitments', child: _CommitmentsPanel())),
  ];
}

class _Choice extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({required this.label, required this.selected, required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Nz.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? c.pillDone : c.panelAlt,
          borderRadius: BorderRadius.circular(Nz.rPill),
          border: Border.all(color: selected ? Colors.transparent : c.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: selected ? c.pillDoneText : c.textMuted), const SizedBox(width: 6)],
          Text(label, style: NzText.smallStrong.copyWith(color: selected ? c.pillDoneText : c.text)),
        ]),
      ),
    );
  }
}

IconData _statusIcon(String s) => switch (s) {
      'unemployed' => Icons.search_rounded,
      'employed' => Icons.badge_outlined,
      'student' => Icons.school_outlined,
      _ => Icons.laptop_mac_rounded,
    };

class _StatusPanel extends StatelessWidget {
  const _StatusPanel();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    return Panel(
      title: t('work.situation'),
      subtitle: s.workStatus.isEmpty ? t('work.situationAsk') : t('work.status.${s.workStatus}Hint'),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final st in workStatuses)
          _Choice(
            label: t('work.status.$st'),
            icon: _statusIcon(st),
            selected: s.workStatus == st,
            onTap: () => app.updateSettings((x) {
              if (x.workStatus == st) return;
              x.workStatus = st;
              x.workEnabled = statusHasHours(st);
            }),
          ),
      ]),
    );
  }
}

class _HoursPanel extends StatelessWidget {
  const _HoursPanel();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    final c = NzColors.of(context);
    final lang = s.lang;
    return Panel(
      title: t('work.hours'),
      subtitle: t('work.hoursHint'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SwitchRow(title: t('work.fixedHours'), subtitle: t('work.fixedHoursSub'), value: s.workEnabled, onChanged: (v) => app.updateSettings((x) => x.workEnabled = v)),
        AnimatedSize(
          duration: Nz.med,
          curve: Nz.ease,
          alignment: Alignment.topCenter,
          child: !s.workEnabled
              ? const SizedBox(width: double.infinity)
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SettingRow(title: t('work.from'), trailing: TimeChip(value: s.workStart, onChanged: (v) => app.updateSettings((x) => x.workStart = v))),
                  SettingRow(title: t('work.to'), trailing: TimeChip(value: s.workEnd, onChanged: (v) => app.updateSettings((x) => x.workEnd = v))),
                  FieldRow(
                    label: t('settings.workDays'),
                    child: Wrap(spacing: 6, runSpacing: 6, children: [
                      for (var d = 1; d <= 7; d++)
                        _Choice(
                          label: weekdayName(d, lang, short: true),
                          selected: s.workDays.contains(d),
                          onTap: () => app.updateSettings((x) {
                            final l = [...x.workDays];
                            l.contains(d) ? l.remove(d) : l.add(d);
                            l.sort();
                            x.workDays = l;
                          }),
                        ),
                    ]),
                  ),
                  Text(t('work.hoursUsed'), style: NzText.tiny.copyWith(color: c.textFaint)),
                ]),
        ),
      ]),
    );
  }
}

class _CommitmentsPanel extends StatelessWidget {
  const _CommitmentsPanel();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final list = commitmentsOf(app.settings);
    final lang = app.settings.lang;
    return Panel(
      title: t('work.commitments'),
      subtitle: t('work.commitmentsHint.${app.settings.workStatus}'),
      trailing: NzIconButton(icon: Icons.add_rounded, size: 34, background: c.accent, color: Colors.black, onTap: () => showCommitmentEditor(context)),
      child: list.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(t('work.noCommitment'), style: NzText.small.copyWith(color: c.textMuted)),
            )
          : Column(children: [
              for (final x in list)
                Pressable(
                  onTap: () => showCommitmentEditor(context, existing: x),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
                    child: Row(children: [
                      Icon(Icons.event_repeat_rounded, size: 18, color: c.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(x.title, style: NzText.bodyStrong.copyWith(color: c.text)),
                          Text(
                            '${x.days.length == 7 ? t('work.everyDay') : x.days.map((d) => weekdayName(d, lang, short: true)).join(' · ')}  ·  ${x.start}–${x.end}',
                            style: NzText.small.copyWith(color: c.textMuted),
                          ),
                        ]),
                      ),
                      Icon(Icons.chevron_right_rounded, color: c.textFaint),
                    ]),
                  ),
                ),
              Align(alignment: Alignment.centerLeft, child: Text(t('work.inCalendar'), style: NzText.tiny.copyWith(color: c.textFaint))),
            ]),
    );
  }
}

Future<void> showCommitmentEditor(BuildContext context, {Commitment? existing}) async {
  final app = context.appRead;
  final title = TextEditingController(text: existing?.title ?? '');
  var days = [...(existing?.days ?? const [1, 2, 3, 4, 5])];
  var start = existing?.start ?? '09:00';
  var end = existing?.end ?? '12:00';
  final lang = app.settings.lang;

  void save(BuildContext ctx) {
    final name = title.text.trim();
    if (name.isEmpty || days.isEmpty) return;
    final c = Commitment(id: existing?.id ?? 'c${DateTime.now().millisecondsSinceEpoch}', title: name, days: days..sort(), start: start, end: end);
    app.updateSettings((x) {
      final l = [...x.commitments.where((r) => !r.startsWith('${c.id}|'))];
      l.add(c.encode());
      x.commitments = l;
    });
    Navigator.pop(ctx);
  }

  await showNzSheet(
    context,
    title: existing == null ? t('work.newCommitment') : t('work.editCommitment'),
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s2, Nz.s5, Nz.s5),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          NzField(controller: title, hint: t('work.commitmentHint'), autofocus: existing == null, icon: Icons.edit_outlined),
          const SizedBox(height: Nz.s3),
          FieldRow(
            label: t('work.days'),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (var d = 1; d <= 7; d++)
                _Choice(
                  label: weekdayName(d, lang, short: true),
                  selected: days.contains(d),
                  onTap: () => set(() => days.contains(d) ? days.remove(d) : days.add(d)),
                ),
            ]),
          ),
          SettingRow(title: t('work.from'), trailing: TimeChip(value: start, onChanged: (v) => set(() => start = v))),
          SettingRow(title: t('work.to'), trailing: TimeChip(value: end, onChanged: (v) => set(() => end = v))),
          const SizedBox(height: Nz.s4),
          Row(children: [
            if (existing != null)
              NzButton(
                label: t('common.delete'),
                kind: BtnKind.danger,
                onTap: () {
                  app.updateSettings((x) => x.commitments = x.commitments.where((r) => !r.startsWith('${existing.id}|')).toList());
                  Navigator.pop(ctx);
                },
              ),
            const Spacer(),
            NzButton(label: t('common.save'), onTap: () => save(ctx)),
          ]),
        ]),
      );
    }),
  );
  title.dispose();
}
